import XCTest
#if os(iOS)
@testable import FlipEcho
#endif

final class FlipEchoTests: XCTestCase {
    func testEveryCombination() throws {
        var profile = Profile()
        for duo in [false,true] {
            for theme in Theme.allCases {
                for mode in Mode.allCases {
                    for level in Level.allCases {
                        let config = Config(duo: duo, mode: mode, level: level, theme: theme)
                        var r = Round(config)
                        XCTAssertTrue(r.valid)
                        XCTAssertEqual(Set(r.cards.map(\.id)).count, level.count*2)
                        for pair in Dictionary(grouping: r.cards, by: \.target).values {
                            XCTAssertEqual(pair.count,2)
                            XCTAssertEqual(pair[0].color == pair[1].color, mode == .classic)
                            XCTAssertEqual(pair[0].asset(config) == pair[1].asset(config), mode == .classic)
                            XCTAssertTrue(r.tap(pair[1].slot))
                            XCTAssertFalse(r.tap(pair[1].slot))
                            XCTAssertTrue(r.tap(pair[0].slot))
                            XCTAssertFalse(r.tap((pair[0].slot + 1) % r.cards.count))
                            XCTAssertEqual(r.phase,.revealing)
                            r.advance()
                            XCTAssertEqual(r.phase,.hit)
                            XCTAssertTrue(r.valid)
                            if !r.complete { r.advance() }
                            XCTAssertFalse(r.tap(pair[0].slot))
                        }
                        XCTAssertTrue(r.complete)
                        XCTAssertEqual(r.attempts,level.count)
                        XCTAssertEqual(r.flips,2*level.count)
                        if duo { XCTAssertEqual(r.score,[level.count,0]) }
                        XCTAssertNotEqual(r.rematch().cards.map(\.target),r.cards.map(\.target))
                        XCTAssertEqual(r.rematch().starter,duo ? 1 : 0)
                        profile.round = r
                        profile.finish()
                        profile.finish()
                    }
                }
            }
        }
        XCTAssertEqual(profile.counts,[24,24])
        XCTAssertEqual(profile.best.count,24)
    }

    func testMissAndRestore() throws {
        var r = Round(Config(duo:true,level:.normal))
        var groups = Array(Dictionary(grouping:r.cards,by: \.target).values)
        func play(_ a:Int,_ b:Int) {
            XCTAssertTrue(r.tap(groups[a][0].slot))
            XCTAssertTrue(r.tap(groups[b][1].slot))
            r.advance()
        }
        for i in 0..<2 { play(i,i); r.advance() }
        play(2,3); r.advance(); r.advance()
        play(2,2); r.advance()
        play(3,4); r.advance(); r.advance()
        XCTAssertEqual(r.score,[2,1])
        play(3,4)
        r.elapse(0.38)
        r = try JSONDecoder().decode(Round.self,from:JSONEncoder().encode(r))
        XCTAssertEqual(r.remaining,0.52,accuracy:0.001)
        XCTAssertTrue(r.valid)
        r.advance()
        XCTAssertEqual(r.turn,0)
        r.advance()
        XCTAssertEqual(r.turn,1)
        play(3,3); r.advance()
        XCTAssertEqual(r.score,[2,2])
        XCTAssertEqual(r.turn,1)
        let equal = r
        play(4,4); r.advance(); play(5,5)
        XCTAssertEqual(r.score,[2,4])
        r = equal
        play(4,5); r.advance(); r.advance()
        play(4,4); r.advance()
        // A miss is impossible with only one pair left. Split before that point.
        XCTAssertEqual(r.score,[3,2])
        // Play from a fresh deal so both branches use only legal taps.
        r = Round(Config(duo:true,level:.normal))
        groups = Array(Dictionary(grouping:r.cards,by: \.target).values)
        for i in 0..<3 { play(i,i); r.advance() }
        play(3,4); r.advance(); r.advance()
        for i in 3..<6 { play(i,i); if !r.complete { r.advance() } }
        XCTAssertTrue(r.complete)
        XCTAssertTrue(r.valid)
        XCTAssertEqual(r.score,[3,3])
        XCTAssertEqual(r.rematch().starter,1)
        XCTAssertEqual(r.rematch(restart:true).starter,0)
    }

    func testSoloRecords() {
        var profile = Profile()
        for (a,s,bestA,bestS) in [(9,48,9,48),(8,54,8,54),(9,30,8,54),(8,49,8,49),(8,49,8,49)] {
            var r = Round(Config(level:.normal))
            let pairs = Array(Dictionary(grouping:r.cards,by: \.target).values)
            for _ in 6..<a {
                _ = r.tap(pairs[0][0].slot); _ = r.tap(pairs[1][0].slot)
                r.elapse(90); r.advance(); r.advance(); r.advance()
            }
            r.elapse(Double(s))
            for p in pairs {
                _ = r.tap(p[0].slot); _ = r.tap(p[1].slot); r.advance()
                if !r.complete { r.advance() }
            }
            XCTAssertEqual(r.flips,2*a)
            XCTAssertEqual(r.seconds,s)
            XCTAssertEqual(r.stars,3)
            profile.round = r
            profile.finish()
            XCTAssertEqual(profile.best[r.config.key],Best(attempts:bestA,seconds:bestS))
        }
        XCTAssertEqual(profile.counts,[5,0])
        for level in Level.allCases {
            var r = Round(Config(level:level))
            for i in 0...20 {
                r.attempts = i
                XCTAssertEqual(r.stars, i <= level.count*3/2 ? 3 : (i <= level.count*2 ? 2 : 1))
            }
        }
    }
}

extension FlipEchoTests {
    func testPersistenceAndFallback() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let store = LocalStore(directory:root)
        XCTAssertFalse(store.load().lost)
        var p = Profile()
        let c = Config(duo:true,mode:.numbers,level:.hard,theme:.shapes)
        XCTAssertTrue(p.preferences.needsDemo(c))
        p.preferences.seen.insert(c.mode)
        XCTAssertTrue(p.preferences.needsDemo(c))
        p.preferences.taughtDuo = true
        XCTAssertFalse(p.preferences.needsDemo(c))
        p.preferences.sound = false
        p.start(Round(c))
        XCTAssertTrue(p.round!.tap(0))
        p.counts = [2,3]
        p.best[c.key] = Best(attempts:10,seconds:30)
        try store.save(p)
        XCTAssertEqual(store.load().profile,p)
        XCTAssertEqual(p.preferences.setup(false),Config())
        XCTAssertEqual(p.preferences.setup(true).level,.hard)
        XCTAssertEqual(p.preferences.setup(true).theme,.poker)
        XCTAssertEqual(p.round?.config.theme,.shapes)
        var corrupt = p
        corrupt.round?.score = [1,1]
        XCTAssertThrowsError(try store.save(corrupt))
        XCTAssertEqual(store.load().profile,p)
        try JSONEncoder().encode(corrupt).write(to:store.primary)
        XCTAssertEqual(store.load().profile,p)
        corrupt.version = 42
        try JSONEncoder().encode(corrupt).write(to:store.backup)
        let lost = store.load()
        XCTAssertTrue(lost.lost)
        XCTAssertNil(lost.profile.round)
        XCTAssertEqual(lost.profile.best,p.best)
        let before = p
        p.resetRecords()
        try store.save(p)
        try Data([0]).write(to:store.primary)
        let restored = store.load().profile
        XCTAssertEqual(restored.counts,[0,0])
        XCTAssertTrue(restored.best.isEmpty)
        XCTAssertEqual(restored.preferences,before.preferences)
        XCTAssertEqual(restored.round,before.round)
        try Data([1]).write(to:store.backup)
        XCTAssertTrue(store.load().lost)
        XCTAssertEqual(store.load().profile.preferences,p.preferences)
    }

    func testFinalWriteFailureAndRetry() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let store = LocalStore(directory:root)
        let blocked = LocalStore(directory:store.primary)
        var p = Profile()
        var r = Round(Config())
        for g in Dictionary(grouping:r.cards,by:\.target).values {
            XCTAssertTrue(r.tap(g[0].slot))
            r.elapse(1.25)
            XCTAssertTrue(r.tap(g[1].slot))
            r.advance()
            if !r.complete { r.advance() }
        }
        p.start(r)
        try store.save(p)
        p.finish()
        XCTAssertThrowsError(try blocked.save(p))
        let frozen = try XCTUnwrap(p.result)
        XCTAssertEqual(frozen.title,"First Clear")
        XCTAssertEqual(frozen.round.seconds,3)
        XCTAssertEqual(store.load().profile,p)
        try store.save(p)
        p.finish()
        try store.save(p)
        let saved = store.load().profile
        XCTAssertEqual(saved.result,frozen)
        XCTAssertTrue(saved.presentResult)
        XCTAssertNil(saved.round)
        XCTAssertEqual(saved.counts,[1,0])
        XCTAssertEqual(saved.best.count,1)
    }

    func testLabelsAndCardMeaning() throws {
        for mode in Mode.allCases {
            for theme in Theme.allCases {
                let c = Config(mode:mode,level:.hard,theme:theme)
                var r = Round(c)
                for card in r.cards {
                    XCTAssertEqual(r.label(card.slot),"Row \(card.slot/4+1), column \(card.slot%4+1). Face down.")
                    XCTAssertFalse(card.name(c).isEmpty)
                }
                let a = r.cards.first { $0.target == 4 && $0.side == 0 }!
                let b = r.cards.first { $0.target == 3 && ($0.side == 1 || mode == .classic) }!
                r.elapse(5)
                XCTAssertEqual(r.seconds,0)
                XCTAssertTrue(r.tap(a.slot))
                XCTAssertTrue(r.label(a.slot).contains(a.name(c)))
                r.elapse(1.9)
                XCTAssertTrue(r.tap(b.slot))
                r.elapse(3)
                XCTAssertEqual(r.seconds,1)
                r.advance()
                XCTAssertEqual(r.phase,.miss)
                XCTAssertTrue(r.valid)
                r.advance()
                XCTAssertTrue(r.label(a.slot).hasSuffix("Face down."))
                r.advance()
                XCTAssertFalse(r.tap(-1))
                XCTAssertEqual(r.flips,2)
                XCTAssertFalse(c.mode.rule.isEmpty)
                XCTAssertFalse(c.detail.isEmpty)
                XCTAssertFalse(c.players.isEmpty)
                XCTAssertFalse(theme.name.isEmpty)
                XCTAssertEqual(r.fullProgress,"0 of 8 pairs found. 8 left.")
            }
        }
        XCTAssertEqual(clockText(3599),"59:59")
        XCTAssertEqual(clockText(3600),"1:00:00")
        XCTAssertEqual(amount(1,"attempt"),"1 attempt")
        XCTAssertEqual(amount(5,"attempt"),"5 attempts")
    }
    func testRecordDescriptions() {
        var r = Round(Config(level:.normal))
        r.attempts = 8
        r.elapsed = 54.99
        let first = Result(round:r,previous:nil)
        XCTAssertFalse(first.improved)
        XCTAssertEqual(first.comparison,"Your first personal best.")
        let improved = Result(round:r,previous:Best(attempts:9,seconds:48))
        XCTAssertEqual(improved.title,"New Best")
        XCTAssertEqual(improved.comparison,"1 fewer attempt than before.")
        let equal = Result(round:r,previous:Best(attempts:8,seconds:54))
        XCTAssertEqual(equal.title,"Personal Best")
        XCTAssertTrue(equal.comparison.contains("Best: 8"))
        r.elapsed = 49
        XCTAssertEqual(Result(round:r,previous:equal.previous).comparison,"Same number of attempts, 5 seconds faster.")
        var two = Round(Config(duo:true,level:.normal))
        for (scores,title) in [([4,2],"Player 1 wins"),([2,4],"Player 2 wins"),([3,3],"Tie")] {
            two.score = scores
            XCTAssertEqual(Result(round:two,previous:nil).title,title)
        }
    }
}

extension FlipEchoTests {
    func testChallengeProgression() throws {
        var profile = Profile()
        XCTAssertEqual(Challenge.last,30)
        for duo in [false,true] {
            XCTAssertEqual(profile.unlocked(duo),1)
            for theme in Theme.allCases {
                var r = Round(Config(duo:duo,theme:theme,stage:1))
                for stage in 1...30 {
                    let c = r.config
                    XCTAssertEqual(c.stage,stage)
                    XCTAssertEqual(c.theme,theme)
                    XCTAssertEqual(r.starter,duo ? (stage-1)%2 : 0)
                    XCTAssertEqual(r.cards.count,4+2*stage)
                    XCTAssertTrue(r.valid)
                    let groups = Dictionary(grouping:r.cards,by:\.target)
                    XCTAssertEqual(Set(r.cards.map { $0.rule(c) }),Set(Mode.allCases))
                    XCTAssertEqual(groups.count,stage+2)
                    var identities = [String:Int]()
                    for card in r.cards {
                        XCTAssertTrue(r.label(card.slot).hasSuffix("Face down."))
                        let identity = card.rule(c).name + card.name(c)
                        if let target = identities[identity] { XCTAssertEqual(target,card.target) }
                        identities[identity] = card.target
                    }
                    for pair in groups.values {
                        XCTAssertEqual(pair.count,2)
                        XCTAssertEqual(pair[0].rule(c),pair[1].rule(c))
                        XCTAssertEqual(pair[0].asset(c) == pair[1].asset(c),pair[0].rule(c) == .classic)
                        XCTAssertTrue(r.tap(pair[1].slot))
                        XCTAssertFalse(r.tap(pair[1].slot))
                        XCTAssertTrue(r.tap(pair[0].slot))
                        r.advance()
                        XCTAssertEqual(r.phase,.hit)
                        if !r.complete { r.advance() }
                    }
                    XCTAssertTrue(r.complete && r.valid)
                    XCTAssertEqual(r.score[r.starter],duo ? r.n : 0)
                    let before = profile.best
                    profile.start(r)
                    profile.finish()
                    profile.finish()
                    XCTAssertTrue(profile.valid)
                    if duo { XCTAssertEqual(profile.best,before) }
                    else { XCTAssertEqual(profile.best[c.key],Best(attempts:r.n,seconds:0)) }
                    XCTAssertEqual(profile.unlocked(duo),theme == .poker ? min(30,stage+1) : 30)
                    XCTAssertEqual(r.rematch(restart:true).config,c)
                    XCTAssertEqual(r.rematch().starter,duo ? 1-r.starter : 0)
                    if stage < 30 { r = try XCTUnwrap(r.nextStage()) }
                    else { XCTAssertNil(r.nextStage()) }
                }
            }
        }
        XCTAssertEqual(profile.counts,[60,60])
        XCTAssertEqual(profile.best.count,60)
        profile.resetRecords()
        XCTAssertEqual(profile.unlocked(false),30)
        XCTAssertTrue(profile.best.isEmpty)
    }

    func testChallengeCrossRuleMissAndSave() throws {
        let config = Config(duo:true,stage:30)
        var r = Round(config)
        let numbers = try XCTUnwrap(r.cards.first { $0.rule(config) == .numbers && $0.faceIndex == 4 })
        let quantity = try XCTUnwrap(r.cards.first { $0.rule(config) == .quantities && $0.faceIndex == 4 && $0.side == 0 })
        XCTAssertTrue(r.tap(numbers.slot))
        XCTAssertTrue(r.tap(quantity.slot))
        r.advance()
        XCTAssertEqual(r.phase,.miss)
        var p = Profile()
        p.start(r)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        let store = LocalStore(directory:dir)
        try store.save(p)
        r = try XCTUnwrap(store.load().profile.round)
        XCTAssertEqual(r,p.round)
        r.advance()
        XCTAssertEqual(r.turn,0)
        r.advance()
        XCTAssertEqual(r.turn,1)
        XCTAssertEqual(r.score,[0,0])
        XCTAssertNotEqual(Config(stage:1).key,Config().key)
        XCTAssertNil(p.preferences.setup(true).stage)
        let legacy = try JSONEncoder().encode(Profile())
        XCTAssertFalse(String(decoding:legacy,as:UTF8.self).contains("stage"))
        XCTAssertEqual(try JSONDecoder().decode(Profile.self,from:legacy).unlocked(false),1)
    }
}

extension FlipEchoTests {
    func testGridFitsChallengeSizes() {
        for size in [CGSize(width:320,height:536),CGSize(width:375,height:635),
                     CGSize(width:390,height:751),CGSize(width:428,height:833),
                     CGSize(width:834,height:1130),CGSize(width:1194,height:770)] {
            for duo in [false,true] {
                let area = GridLayout.challengeArea(size,duo:duo)
                for i in 1...Challenge.last {
                    let c = Config(duo:duo,stage:i)
                    let g = GridLayout(config:c,width:area.width,height:area.height)
                    XCTAssertGreaterThanOrEqual(g.width,44)
                    XCTAssertGreaterThanOrEqual(g.height,44)
                    XCTAssertGreaterThanOrEqual(g.rows*g.columns,c.pairCount*2)
                    XCTAssertLessThan((g.rows-1)*g.columns,c.pairCount*2)
                    XCTAssertLessThanOrEqual(CGFloat(g.columns)*(g.width+g.xGap)-g.xGap,area.width+0.01)
                    if size.width >= 375 { XCTAssertFalse(g.scrolls,"Stage \(i) at \(size)") }
                    if i == Challenge.last && size.width >= 375 {
                        XCTAssertEqual(g.rows,8)
                        XCTAssertEqual(g.columns,8)
                    }
                }
            }
        }
    }

    func testChallengeCannotCorruptLegacyRecords() throws {
        var profile = Profile()
        for mode in Mode.allCases {
            for level in Level.allCases {
                for theme in Theme.allCases {
                    profile.best[Config(mode:mode,level:level,theme:theme).key] = Best(attempts:8,seconds:46)
                }
            }
        }
        let old = profile.best
        for theme in Theme.allCases {
            for stage in 1...30 {
                profile.best[Config(theme:theme,stage:stage).key] = Best(attempts:stage+2,seconds:90)
            }
        }
        XCTAssertEqual(profile.best.count,84)
        XCTAssertTrue(profile.valid)
        for (key,value) in old { XCTAssertEqual(profile.best[key],value) }
        profile.clearedStages = [31,0]
        XCTAssertFalse(profile.valid)
        profile.clearedStages = [2]
        XCTAssertFalse(profile.valid)
        for level in Level.allCases {
            let c = Config(level:level)
            let g = GridLayout(config:c,width:356,height:460)
            XCTAssertEqual(g.columns,level.columns)
            XCTAssertEqual(g.rows*g.columns,level.count*2)
        }
    }
}
