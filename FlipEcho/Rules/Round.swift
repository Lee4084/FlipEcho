import Foundation

enum Mode: Int, Codable, CaseIterable {
    case classic, numbers, quantities
    var name:String { ["Classic","Numbers","Quantities"][rawValue] }
    var rule:String {
        ["Match two identical cards.","Match the numbers. Ignore the symbols.","Match the number to the symbol count."][rawValue]
    }
}
enum Level: Int, Codable, CaseIterable {
    case starter, easy, normal, hard
    var count:Int { [3,4,6,8][rawValue] }
    var name:String { ["Starter","Easy","Normal","Hard"][rawValue] }
    var columns:Int { self == .starter ? 3 : 4 }
}
enum Theme: Int, Codable, CaseIterable {
    case poker, shapes
    var name:String { self == .poker ? "Playing Cards" : "Geometric Shapes" }
}
struct Config: Codable, Equatable {
    var duo = false
    var mode: Mode = .classic
    var level: Level = .starter
    var theme: Theme = .poker
    var stage:Int?
    var isChallenge:Bool { stage != nil }
    var pairCount:Int { stage.map { $0 + 2 } ?? level.count }
    var stageName:String { stage.map { "Stage \($0)" } ?? level.name }
    var columns:Int {
        guard isChallenge else { return level.columns }
        switch pairCount*2 {
        case 6: return 3
        case 8,12,16: return 4
        case 10,14,18,20: return 5
        case 21...36: return 6
        case 38...42,50: return 7
        default: return 8
        }
    }
    var players:String { duo ? "Two Players" : "Solo" }
    var key:String {
        if let stage { return "challenge-\(theme.rawValue)-\(stage)" }
        return "\(mode.rawValue)-\(theme.rawValue)-\(level.rawValue)"
    }
    var detail:String { "\(isChallenge ? "Challenge" : mode.name)  ·  \(stageName)" }
}
// Targets 0...7, 8...15 and 16...23 are distinct even when the printed
// number is the same. The last eight use Classic faces from the other theme.
enum Challenge {
    static let last = 30
    static func deck(_ n:Int) -> [Card] {
        let classic = Array(0..<8).shuffled()
        let extra = Array(24..<32).shuffled()
        var targets = [Int]()
        for i in 0..<8 {
            targets += [classic[i],8+i,16+i]
        }
        targets += extra
        let colors = Array(0..<8).shuffled()
        let offset = Int.random(in:1...7)
        return targets.prefix(n).flatMap { target -> [Card] in
            let i = target % 8
            if target < 8 || target >= 24 { return [Card(target),Card(target)] }
            let index = (i + (target >= 16 ? 3 : 0)) % 8
            return [Card(target,0,colors[index]),Card(target,1,colors[(index+offset)%8])]
        }
    }
}

struct Card: Codable, Identifiable, Equatable {
    let id: UUID
    let target: Int
    let side: Int
    let color: Int
    var slot: Int
    init(_ target:Int,_ side:Int = 0,_ color:Int? = nil) {
        id = UUID()
        self.target = target
        self.side = side
        self.color = color ?? (target + 3*side)%8
        slot = 0
    }
    var faceIndex:Int { target % 8 }
    func rule(_ c:Config) -> Mode {
        guard c.isChallenge else { return c.mode }
        switch target {
        case 8..<16: return .numbers
        case 16..<24: return .quantities
        default: return .classic
        }
    }
    private func faceConfig(_ c:Config) -> Config {
        let theme:Theme = target < 24 ? c.theme : (c.theme == .poker ? .shapes : .poker)
        return Config(mode:rule(c),theme:theme)
    }
    func asset(_ config:Config,compact:Bool = false) -> String {
        let c = faceConfig(config)
        let shape = c.theme == .shapes && !(c.mode == .quantities && side == 0)
        return "f\(shape ? 1 : 0)\(c.mode.rawValue)\(faceIndex)\(side)\(color)\(shape && compact ? 1 : 0)"
    }
    func name(_ config:Config) -> String {
        let c = faceConfig(config)
        let target = faceIndex
        let shapes = ["circle","triangle","square","diamond","pentagon","hexagon","star","cross"]
        let suits = ["hearts","clubs","spades","diamonds"]
        let n = target+1
        switch c.mode {
        case .classic:
            if c.theme == .shapes { return shapes[target] }
            return "\([7,2,5,8,4,5,1,3][target]) of \(suits[[0,1,2,3,1,0,3,2][target]])"
        case .numbers:
            if c.theme == .shapes { return "\(n) with a \(shapes[(target+side*3)%8])" }
            return "\(n) of \(suits[(target+side)%4])"
        case .quantities:
            if side == 0 { return "Number \(n)" }
            if c.theme == .poker {
                let suit = suits[target%4]
                return "\(n) " + (n == 1 ? String(suit.dropLast()) : suit)
            }
            let shape = shapes[(target+7)%8]
            return "\(n) " + shape + (n == 1 ? "" : (shape == "cross" ? "es" : "s"))
        }
    }
}

enum Phase:String,Codable { case live, revealing, hit, miss, closing }
struct Round: Codable, Equatable {
    let id: UUID
    let config:Config
    let cards:[Card]
    let starter:Int
    var turn:Int
    var score = [0,0]
    var matched = Set<Int>()
    var selected = [Int]()
    var attempts = 0
    var elapsed:TimeInterval = 0
    var phase = Phase.live
    var remaining:TimeInterval = 0
    var n:Int { config.pairCount }
    var complete:Bool { matched.count == n }
    var seconds:Int { Int(elapsed) }
    var flips:Int { attempts*2 + (selected.count == 1 ? 1 : 0) }
    var stars:Int { attempts <= n*3/2 ? 3 : (attempts <= n*2 ? 2 : 1) }
    var progress:String { "\(matched.count) of \(n) pairs found" }
    var fullProgress:String { "\(progress). \(n - matched.count) left." }
    var running:Bool { phase == .live && flips > 0 && !config.duo && !complete }

    init(_ config:Config, starter:Int = 0, avoiding:[Int] = []) {
        id = UUID()
        self.config = config
        self.starter = starter
        turn = starter
        var deck:[Card]
        if config.isChallenge {
            deck = Challenge.deck(config.pairCount)
        } else {
            let classic = config.mode == .classic
            let targets = Array((classic ? Array(0..<8).shuffled() : Array(0..<8)).prefix(config.level.count))
            let a = Array(0..<8).shuffled()
            var b = a.shuffled()
            while zip(a,b).contains(where: ==) { b.shuffle() }
            deck = targets.flatMap { i in
                classic ? [Card(i),Card(i)] : [Card(i,0,a[i]),Card(i,1,b[i])]
            }
        }
        repeat { deck.shuffle() } while deck.map(\.target) == avoiding
        for i in deck.indices { deck[i].slot = i }
        cards = deck
    }

    func nextStage() -> Round? {
        guard complete, let stage = config.stage, stage < Challenge.last else { return nil }
        var next = config
        next.stage = stage + 1
        return Round(next,starter:next.duo ? 1-starter : 0)
    }

    func rematch(restart:Bool = false) -> Round {
        Round(config,starter:config.duo && !restart ? 1-starter : starter,avoiding:cards.map(\.target))
    }
    func isUp(_ i:Int) -> Bool {
        matched.contains(cards[i].target) || (phase != .closing && selected.contains(i))
    }
    func label(_ i:Int, columns override:Int? = nil) -> String {
        let columns = override ?? config.columns
        let address = "Row \(i/columns + 1), column \(i%columns + 1). "
        guard isUp(i) else { return address + "Face down." }
        let rule = config.isChallenge ? cards[i].rule(config).name + ". " : ""
        return address + rule + cards[i].name(config) + (matched.contains(cards[i].target) ? ". Matched." : ". Face up.")
    }
    mutating func tap(_ i:Int) -> Bool {
        guard cards.indices.contains(i), phase == .live, !isUp(i) else { return false }
        selected.append(i)
        if selected.count == 2 {
            attempts += 1
            phase = .revealing
            remaining = 0.11
        }
        return true
    }
    mutating func elapse(_ seconds:TimeInterval) {
        if running { elapsed += max(0,seconds) }
        if phase != .live { remaining = max(0,remaining-max(0,seconds)) }
    }
    mutating func advance() {
        switch phase {
        case .live: return
        case .revealing:
            let a = cards[selected[0]], b = cards[selected[1]]
            // Classic targets represent a unique full face. Numeric targets represent 1...N.
            if a.target == b.target && (a.rule(config) != .quantities || a.side != b.side) {
                matched.insert(a.target)
                if config.duo { score[turn] += 1 }
                phase = .hit
                remaining = 0.4
            } else {
                phase = .miss
                remaining = 0.9
            }
        case .miss:
            phase = .closing
            remaining = 0.11
        case .closing, .hit:
            if phase == .closing && config.duo { turn = 1-turn }
            selected.removeAll()
            phase = .live
            remaining = 0
        }
    }

    var valid:Bool {
        guard config.stage.map({ (1...Challenge.last).contains($0) }) ?? true,
              cards.count == 2*n, Set(cards.map(\.id)).count == 2*n,
              cards.enumerated().allSatisfy({ $0.offset == $0.element.slot && (0..<8).contains($0.element.color) }),
              [0,1].contains(turn), [0,1].contains(starter), score.count == 2,
              score.allSatisfy({ (0...n).contains($0) }),
              config.duo ? score.reduce(0,+) == matched.count : (score == [0,0] && turn == 0 && starter == 0),
              elapsed >= 0, elapsed < 1e12, attempts >= matched.count, attempts < Int.max/2,
              remaining >= 0, remaining <= 0.9, Set(selected).count == selected.count,
              selected.allSatisfy(cards.indices.contains), phase == .live ? selected.count < 2 : selected.count == 2
        else { return false }
        let groups = Dictionary(grouping:cards,by:\.target)
        guard groups.count == n, matched.isSubset(of:groups.keys) else { return false }
        if config.isChallenge {
            let ids = Set(groups.keys)
            let classicCount = min(8,(n+2)/3)
            let numbersCount = min(8,(n+1)/3)
            let quantitiesCount = min(8,n/3)
            guard ids.allSatisfy({ (0..<32).contains($0) }),
                  ids.filter({ $0 < 8 }).count == classicCount,
                  ids.filter({ $0 >= 24 }).count == max(0,n-24),
                  Set(8..<(8+numbersCount)).isSubset(of:ids),
                  Set(16..<(16+quantitiesCount)).isSubset(of:ids) else { return false }
        }
        for (i,pair) in groups {
            guard pair.count == 2 else { return false }
            if pair[0].rule(config) == .classic {
                guard config.isChallenge || (0..<8).contains(i), pair.allSatisfy({ $0.side == 0 && $0.color == i % 8 }) else { return false }
            } else {
                guard config.isChallenge || (0..<n).contains(i), Set(pair.map(\.side)) == [0,1], pair[0].color != pair[1].color else { return false }
            }
        }
        let picked = selected.map { cards[$0].target }
        if phase == .hit { return picked[0] == picked[1] && matched.contains(picked[0]) }
        if phase == .miss || phase == .closing, picked[0] == picked[1] { return false }
        return !complete && matched.isDisjoint(with:picked)
    }
}

func clockText(_ seconds:Int) -> String {
    let short = String(format:"%02d:%02d",seconds/60%60,seconds%60)
    return seconds < 3600 ? short : "\(seconds/3600):" + short
}
func amount(_ value:Int,_ unit:String) -> String { "\(value) \(unit)" + (value == 1 ? "" : "s") }
