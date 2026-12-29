import XCTest
import SwiftUI
@testable import FlipEcho

// Design fixtures live exclusively in the test bundle.
@MainActor
final class DeviceTests:XCTestCase {
    typealias Dict = [String:Any]
    func sample(_ s:Dict) throws -> Round {
        let c = config(s)
        let order = try XCTUnwrap(s["order"] as? [Int])
        let cards = order.enumerated().map { i,id -> Card in
            var card = Card(id,c.mode != .classic && order.firstIndex(of:id) != i ? 1 : 0)
            card.slot = i
            return card
        }
        var r = Round(c,starter:s["starter"] as? Int ?? 0)
        var dict = try XCTUnwrap(JSONSerialization.jsonObject(with:JSONEncoder().encode(r)) as? Dict)
        dict["cards"] = try JSONSerialization.jsonObject(with:JSONEncoder().encode(cards))
        r = try JSONDecoder().decode(Round.self,from:JSONSerialization.data(withJSONObject:dict))
        r.turn = s["turn"] as? Int ?? 0
        r.matched = Set(s["found"] as? [Int] ?? [])
        r.selected = s["top"] as? [Int] ?? []
        r.score = c.duo ? (s["score"] as? [Int] ?? [0,0]) : [0,0]
        r.attempts = s["attempts"] as? Int ?? 0
        r.elapsed = Double(s["ms"] as? Int ?? 0)/1000
        r.phase = ["miss":Phase.miss,"win":.hit,"locked":.revealing][s["phase"] as? String ?? ""] ?? .live
        r.remaining = 0.9
        return r
    }
    func config(_ s:Dict) -> Config {
        Config(duo:s["duo"] as? Bool ?? false,mode:Mode.allCases[s["m"] as? Int ?? 0],
               level:Level.allCases[s["d"] as? Int ?? 0],theme:Theme.allCases[s["t"] as? Int ?? 0])
    }
    func configure(_ game:Game,_ s:Dict) throws {
        let name = s["page"] as? String ?? "home"
        game.page = ["table":Page.board,"pause":.pause,"result":.results,"records":.records,"setup":.setup,"settings":.settings,"privacy":.privacy,"help":.help,"demo":.demo][name] ?? .home
        game.config = config(s)
        game.demo = game.config
        game.review = s["review"] as? Bool ?? false
        game.missExample = s["demo"] as? Int == 1
        game.panel = Panel(rawValue:s["pop"] as? String ?? "")
        var p = Profile()
        p.preferences.theme = Theme.allCases[s["pref"] as? Int ?? 0]
        p.preferences.vibration = s["vibe"] as? Bool ?? false
        p.preferences.sound = s["sound"] as? Bool ?? false
        p.counts = s["counts"] as? [Int] ?? [0,0]
        p.best = (s["best"] as? [String:[Int]] ?? [:]).mapValues { Best(attempts:$0[0],seconds:$0[1]) }
        if let b = (s["b"] ?? s["save"]) as? Dict {
            let r = try sample(b)
            if game.page == .results {
                let z = (s["prev"] as? [Int]).map { Best(attempts:$0[0],seconds:$0[1]) }
                p.result = Result(round:r,previous:z)
            } else { p.round = r }
        }
        game.profile = p
        if game.page == .board && game.panel == nil { game.resume() }
    }

    private func challengeScreen(_ game:Game,kind:String) throws {
        let duo = ["duo","landscape"].contains(kind)
        let c = Config(duo:duo,theme:duo ? .shapes : .poker,stage:30)
        game.panel = nil
        game.profile = Profile()
        game.profile.clearedStages = [29,29]
        game.config = c
        if kind == "picker" { game.challenge(); return }
        if kind == "guide" { game.showDemo(c,replay:false); return }
        var r = Round(c)
        let groups = Dictionary(grouping:r.cards,by:\.target)
        let complete = kind == "complete"
        for pair in groups.values.prefix(complete ? 32 : 22) {
            XCTAssertTrue(r.tap(pair[0].slot))
            XCTAssertTrue(r.tap(pair[1].slot))
            r.advance()
            if !r.complete { r.advance() }
        }
        if !complete {
            let card = try XCTUnwrap(r.cards.first { !r.isUp($0.slot) })
            XCTAssertTrue(r.tap(card.slot))
        }
        game.profile.start(r)
        if complete {
            game.profile.finish()
            game.page = .results
        } else {
            game.resume()
        }
    }

    func testDeviceScreens() async throws {
        let file = try XCTUnwrap(Bundle(for:Self.self).url(forResource:"Boards",withExtension:"json"))
        var fixtures = try XCTUnwrap(JSONSerialization.jsonObject(with:Data(contentsOf:file)) as? [Dict])
        for (index,kind) in ["picker","guide","solo","duo","se","small","pad","landscape","complete"].enumerated() {
            fixtures.append(["id":"Challenge-\(index+1)-\(kind)", "s":["challenge":true,"kind":kind]])
        }
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene:scene)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { window.isHidden = true; try? FileManager.default.removeItem(at:dir) }
        let standard = Game(store:LocalStore(directory:dir))
        let silent = Game(store:LocalStore(directory:dir),feedback:Feedback(supportsHaptics:false))
        window.windowLevel = .normal + 1
        window.isHidden = false
        for fixture in fixtures {
            let s = try XCTUnwrap(fixture["s"] as? Dict)
            let id = try XCTUnwrap(fixture["id"] as? String)
            let kind = s["kind"] as? String ?? ""
            let custom = ["se":CGSize(width:320,height:568),"small":CGSize(width:375,height:667),
                          "pad":CGSize(width:834,height:1194),"tablet":CGSize(width:834,height:1194),
                          "landscape":CGSize(width:1194,height:834)][kind]
            let game = s["noVibe"] as? Bool == true ? silent : standard
            if s["challenge"] as? Bool == true {
                try challengeScreen(game,kind:kind)
            } else {
                try configure(game,s)
            }
            let root = ContentView(game:game).environment(\.sizeCategory,kind == "xl" ? .extraExtraExtraLarge : .large)
            let host = UIHostingController(rootView:root)
            window.rootViewController = host
            if let custom {
                host.view.frame = CGRect(origin:.zero,size:custom)
            }
            host.view.layoutIfNeeded()
            try await Task.sleep(nanoseconds:140_000_000)
            let screenshot = autoreleasepool { () -> UIImage in
                let view = host.view!
                if let custom { view.frame = CGRect(origin:.zero,size:custom) }
                view.layoutIfNeeded()
                let format = UIGraphicsImageRendererFormat()
                format.scale = custom == nil ? 2 : 1
                return UIGraphicsImageRenderer(bounds:view.bounds,format:format).image { _ in
                    view.drawHierarchy(in:view.bounds,afterScreenUpdates:true)
                }
            }
            let attachment = XCTAttachment(image:screenshot,quality:.original)
            attachment.name = id
            attachment.lifetime = .keepAlways
            add(attachment)
            window.rootViewController = nil
        }
    }

    func testGameFlow() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        let store = LocalStore(directory:dir)
        let game = Game(store:store)
        game.settings { $0.sound = false }
        game.setup(false)
        game.requestGame()
        XCTAssertEqual(game.page,.demo)
        game.finishDemo()
        game.tap(0)
        game.pause()
        let saved = try XCTUnwrap(game.profile.round)
        game.saveHome()
        game.setup(true)
        game.requestGame()
        game.finishDemo()
        XCTAssertEqual(game.panel,.replace)
        game.cancel()
        XCTAssertEqual(game.page,.setup)
        XCTAssertEqual(game.profile.round,saved)
        game.resume()
        let different = try XCTUnwrap(saved.cards.first { $0.target != saved.cards[0].target })
        game.tap(different.slot)
        try await Task.sleep(nanoseconds:160_000_000)
        game.tick()
        game.deactivate()
        XCTAssertEqual(game.page,.pause)
        XCTAssertEqual(game.profile.round?.phase,.miss)
        let resumed = Game(store:store)
        resumed.resume()
        try await Task.sleep(nanoseconds:950_000_000)
        resumed.tick()
        XCTAssertEqual(resumed.profile.round?.phase,.closing)
        try await Task.sleep(nanoseconds:150_000_000)
        resumed.tick()
        XCTAssertEqual(resumed.profile.round?.phase,.live)
        resumed.pause()
        resumed.saveHome()
        resumed.reset()
        XCTAssertEqual(resumed.profile.round?.attempts,1)
        XCTAssertFalse(resumed.profile.preferences.sound)
    }
}

extension DeviceTests {
    func testFrozenResultRetry() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let store = LocalStore(directory:root.appendingPathComponent("session"))
        let game = Game(store:store)
        game.settings { $0.sound = false }
        game.launch(Round(Config(duo:true)))
        let cards = try XCTUnwrap(game.profile.round?.cards)
        for group in Dictionary(grouping:cards,by:\.target).values {
            game.tap(group[0].slot)
            game.tap(group[1].slot)
            try await Task.sleep(nanoseconds:140_000_000)
            game.tick()
            if game.profile.round?.complete != true {
                try await Task.sleep(nanoseconds:430_000_000)
                game.tick()
            }
        }
        let frozen = try XCTUnwrap(game.profile.round)
        XCTAssertEqual(frozen.score,[3,0])
        let parked = root.appendingPathComponent("parked")
        try FileManager.default.moveItem(at:store.directory,to:parked)
        try Data([1]).write(to:store.directory)
        try await Task.sleep(nanoseconds:450_000_000)
        game.tick()
        XCTAssertEqual(game.panel,.final)
        game.retry()
        game.tap(1)
        game.deactivate()
        XCTAssertEqual(game.profile.round,frozen)
        XCTAssertEqual(game.profile.counts,[0,0])
        game.active = true
        try FileManager.default.removeItem(at:store.directory)
        try FileManager.default.moveItem(at:parked,to:store.directory)
        game.retry()
        game.retry()
        XCTAssertEqual(game.page,.results)
        XCTAssertEqual(game.profile.counts,[0,1])
        XCTAssertEqual(game.profile.result?.round.score,[3,0])
        XCTAssertEqual(Game(store:store).page,.results)
        game.home()
        XCTAssertEqual(Game(store:store).page,.home)
    }
}

extension DeviceTests {
    func testChallengeFlow() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        let store = LocalStore(directory:dir)
        let game = Game(store:store)
        game.settings { $0.sound = false }
        game.setup(true)
        game.challenge()
        XCTAssertEqual(game.config.stage,1)
        game.config.stage = 30
        game.requestGame()
        XCTAssertEqual(game.page,.challenge)
        game.config.stage = 1
        game.showDemo(game.config,replay:true)
        game.finishDemo()
        XCTAssertEqual(game.page,.challenge)
        game.requestGame()
        XCTAssertEqual(game.page,.demo)
        game.finishDemo()
        XCTAssertEqual(game.page,.board)
        let cards = try XCTUnwrap(game.profile.round?.cards)
        XCTAssertEqual(cards.count,6)
        for pair in Dictionary(grouping:cards,by:\.target).values {
            game.tap(pair[0].slot)
            game.tap(pair[1].slot)
            try await Task.sleep(nanoseconds:150_000_000)
            game.tick()
            try await Task.sleep(nanoseconds:450_000_000)
            game.tick()
        }
        XCTAssertEqual(game.page,.results)
        let restored = Game(store:store)
        XCTAssertEqual(restored.page,.results)
        XCTAssertEqual(restored.profile.unlocked(false),1)
        XCTAssertEqual(restored.profile.unlocked(true),2)
        let next = try XCTUnwrap(restored.profile.result?.round.nextStage())
        restored.launch(next)
        XCTAssertEqual(restored.profile.round?.turn,1)
        XCTAssertEqual(restored.profile.round?.cards.count,8)
        restored.tap(0)
        restored.pause()
        restored.saveHome()
        let loaded = Game(store:store)
        loaded.setup(false)
        loaded.challenge()
        loaded.requestGame()
        XCTAssertEqual(loaded.panel,.replace)
        loaded.cancel()
        XCTAssertEqual(loaded.page,.challenge)
        loaded.backToSetup()
        XCTAssertNil(loaded.config.stage)
        loaded.resume()
        XCTAssertEqual(loaded.profile.round?.selected,[0])
        XCTAssertEqual(loaded.profile.round?.config.stage,2)
        XCTAssertEqual(loaded.profile.round?.cards,next.cards)
    }
}
