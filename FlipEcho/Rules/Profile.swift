import Foundation

struct Best:Codable,Equatable {
    let attempts:Int
    let seconds:Int
    func beats(_ other:Best) -> Bool { (attempts,seconds) < (other.attempts,other.seconds) }
}
struct Result:Codable,Equatable {
    let round:Round
    let previous:Best?
    var improved:Bool {
        guard let previous else { return false }
        return Best(attempts:round.attempts,seconds:round.seconds).beats(previous)
    }
    var title:String {
        if round.config.duo {
            return round.score[0] == round.score[1] ? "Tie" : "Player \(round.score[0] > round.score[1] ? 1 : 2) wins"
        }
        return previous == nil ? "First Clear" : (improved ? "New Best" : "Personal Best")
    }
    var comparison:String {
        guard let previous else { return "Your first personal best." }
        if !improved { return "\(amount(round.attempts,"attempt")) this game. Best: \(previous.attempts)." }
        if round.attempts < previous.attempts {
            return amount(previous.attempts-round.attempts,"fewer attempt") + " than before."
        }
        return "Same number of attempts, \(amount(previous.seconds-round.seconds,"second")) faster."
    }
}
struct Preferences: Codable,Equatable {
    var theme = Theme.poker
    var sound = true
    var vibration = false
    var last = [Config(),Config(duo:true)]
    var seen = Set<Mode>()
    var taughtDuo = false
    var taughtChallenge:Bool?
    func setup(_ duo:Bool) -> Config {
        var c = last[duo ? 1 : 0]
        c.theme = theme
        return c
    }
    func needsDemo(_ c:Config) -> Bool { (c.isChallenge ? taughtChallenge != true : !seen.contains(c.mode)) || (c.duo && !taughtDuo) }
}
struct Profile: Codable,Equatable {
    var version = 1
    var preferences = Preferences()
    var counts = [0,0]
    var best = [String:Best]()
    var round:Round?
    var result:Result?
    var presentResult = false
    // Optional so older saves decode with both tracks at stage one.
    var clearedStages:[Int]?
    func cleared(_ duo:Bool) -> Int { clearedStages?[duo ? 1 : 0] ?? 0 }
    func unlocked(_ duo:Bool) -> Int { min(Challenge.last,cleared(duo)+1) }

    mutating func start(_ next:Round) {
        round = next
        presentResult = false
        if !next.config.isChallenge { preferences.last[next.config.duo ? 1 : 0] = next.config }
    }
    mutating func finish() {
        guard let r = round, r.complete, result?.round.id != r.id else { return }
        let c = r.config
        if let stage = c.stage {
            var progress = clearedStages ?? [0,0]
            progress[c.duo ? 1 : 0] = max(cleared(c.duo),stage)
            clearedStages = progress
        }
        let old = best[c.key]
        let new = Best(attempts:r.attempts,seconds:r.seconds)
        counts[c.duo ? 1 : 0] += 1
        if !c.duo && (old.map { new.beats($0) } ?? true) { best[c.key] = new }
        result = Result(round:r,previous:c.duo ? nil : old)
        round = nil
        presentResult = true
    }
    mutating func resetRecords() {
        best = [:]
        counts = [0,0]
        result = nil
        presentResult = false
    }
    var valid:Bool {
        guard version == 1, counts.count == 2, counts.allSatisfy({$0 >= 0 && $0 < Int.max}),
              preferences.last.map(\.duo) == [false,true], best.count <= 24 + Challenge.last*2,
              preferences.last.allSatisfy({ !$0.isChallenge }),
              clearedStages.map({ $0.count == 2 && $0.allSatisfy { (0...Challenge.last).contains($0) } }) ?? true,
              best.values.allSatisfy({$0.attempts > 0 && $0.seconds >= 0}),
              !presentResult || (round == nil && result != nil) else { return false }
        if let r = result?.round, !r.valid || !r.complete || r.id == round?.id { return false }
        return round?.valid ?? true
    }
}

struct LocalStore {
    let directory: URL
    init(directory: URL = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("FlipMatch")) {
        self.directory = directory
    }
    var primary:URL { directory.appendingPathComponent("round.json") }
    var backup:URL { directory.appendingPathComponent("backup.json") }
    var history:URL { directory.appendingPathComponent("history.json") }

    func save(_ profile:Profile) throws {
        guard profile.valid else { throw CocoaError(.fileWriteUnknown) }
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        var folder = directory
        var attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try? folder.setResourceValues(attributes)
        let data = try JSONEncoder().encode(profile)
        // The atomic rename commits progress, best and completion count together.
        try data.write(to:primary,options:.atomic)
        try? data.write(to:backup,options:.atomic)
        var summary = profile
        summary.round = nil
        summary.result = nil
        summary.presentResult = false
        try? JSONEncoder().encode(summary).write(to:history,options:.atomic)
    }

    func load() -> (profile:Profile,lost:Bool) {
        let decoder = JSONDecoder()
        var damaged = false
        var salvage:Profile?
        for url in [primary,backup,history] where FileManager.default.fileExists(atPath:url.path) {
            damaged = true
            guard let data = try? Data(contentsOf:url) else { continue }
            if var p = try? decoder.decode(Profile.self,from:data), p.valid {
                if p.round?.complete == true { p.finish() }
                return (p,url == history)
            }
            if var object = try? JSONSerialization.jsonObject(with:data) as? [String:Any] {
                object.removeValue(forKey:"round")
                object.removeValue(forKey:"result")
                object["version"] = 1
                object["presentResult"] = false
                if let bytes = try? JSONSerialization.data(withJSONObject:object),
                   let p = try? decoder.decode(Profile.self,from:bytes),p.valid, salvage == nil { salvage = p }
            }
        }
        return (salvage ?? Profile(),damaged)
    }
}
