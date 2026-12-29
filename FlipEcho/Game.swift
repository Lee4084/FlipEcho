import Foundation
import UIKit
import Combine

enum Page:Hashable { case home, setup, challenge, help, demo, board, pause, results, records, settings, privacy }
enum Panel:String { case choose, lost, replace, restart, reset, write, final, resetError, cleared, support, link, unavailable, copied }

@MainActor
final class Game: ObservableObject {
    @Published var profile:Profile
    @Published var page = Page.home
    @Published var panel:Panel?
    @Published var config = Config()
    @Published var demo = Config()
    @Published var missExample = false
    @Published var active = true
    @Published var waitingForSpeech = false
    var boardColumns:Int?
    var review = false
    var demoSource = Page.setup
    var helpSource = Page.home
    let feedback:Feedback
    let store:LocalStore
    private var retryAction:(()->Void)?
    private var stamp = ProcessInfo.processInfo.systemUptime
    private var lastSnapshot = 0.0
    private var spoken = ""
    private var pauseAfterRetry = false
    private var now:TimeInterval { ProcessInfo.processInfo.systemUptime }

    init(store supplied:LocalStore? = nil, feedback:Feedback? = nil) {
        self.feedback = feedback ?? Feedback()
        let store = supplied ?? LocalStore()
        self.store = store
        let loaded = store.load()
        profile = loaded.profile
        if loaded.lost { panel = .lost }
        else if profile.presentResult { page = .results }
    }

    func commit(_ next:Profile, error failure:Panel = .write, then:@escaping ()->Void = {}) {
        do {
            try store.save(next)
            profile = next
            retryAction = nil
            panel = nil
            then()
        } catch {
            panel = failure
            retryAction = { [weak self] in self?.commit(next,error:failure,then:then) }
        }
    }
    func retry() {
        retryAction?()
        if panel == nil && pauseAfterRetry {
            pauseAfterRetry = false
            if page == .board { pause() }
        }
    }
    func cancel() { retryAction = nil; panel = nil }
    func settings(_ update:(inout Preferences)->Void) {
        var p = profile
        update(&p.preferences)
        commit(p)
    }
    func reset() {
        var p = profile
        p.resetRecords()
        commit(p,error:.resetError) { [weak self] in self?.panel = .cleared }
    }
    func setup(_ duo:Bool) {
        panel = nil
        config = profile.preferences.setup(duo)
        page = .setup
    }
    func challenge() {
        config.stage = profile.unlocked(config.duo)
        page = .challenge
    }
    func backToSetup() {
        config.stage = nil
        page = .setup
    }
    func help() { helpSource = page; page = .help }
    func showDemo(_ c:Config, replay:Bool) {
        demoSource = page
        missExample = false
        demo = c
        review = replay
        page = .demo
    }
    func requestGame() {
        if let stage = config.stage, !(1...profile.unlocked(config.duo)).contains(stage) { return }
        if profile.preferences.needsDemo(config) { showDemo(config,replay:false) }
        else { authorize() }
    }
    func finishDemo() {
        if review { page = demoSource; return }
        var p = profile
        if demo.isChallenge { p.preferences.taughtChallenge = true }
        else { p.preferences.seen.insert(demo.mode) }
        if demo.duo { p.preferences.taughtDuo = true }
        commit(p) { [weak self] in
            guard let self else { return }
            self.page = self.demoSource
            self.authorize()
        }
    }
    func authorize() {
        if profile.round != nil { panel = .replace }
        else { launch() }
    }
    func launch(_ next:Round? = nil) {
        var p = profile
        let oldOrder = (profile.round ?? profile.result?.round)?.cards.map(\.target) ?? []
        p.start(next ?? Round(config,avoiding:oldOrder))
        commit(p) { [weak self] in self?.resume() }
    }
    func home() {
        if profile.presentResult {
            var p = profile
            p.presentResult = false
            commit(p) { [weak self] in self?.page = .home }
        } else { page = .home }
    }

    func resume() {
        guard let r = profile.round else { return }
        stamp = now
        lastSnapshot = stamp
        page = active ? .board : .pause
        if r.phase == .miss { speakMiss(r) }
    }
    func pause() {
        guard page == .board, panel == nil, var r = profile.round else { return }
        page = .pause
        waitingForSpeech = false
        r.elapse(now-stamp)
        var p = profile
        p.round = r
        if r.complete { p.finish() }
        commit(p,error:r.complete ? .final : .write) { [weak self] in
            if r.complete { self?.page = .results }
        }
    }
    func saveHome() {
        commit(profile) { [weak self] in self?.page = .home }
    }
    func deactivate() {
        if page == .board && panel != nil { pauseAfterRetry = true }
        if active { pause() }
        active = false
    }
    func tap(_ i:Int, columns:Int? = nil) {
        guard active, page == .board, panel == nil, var r = profile.round else { return }
        let t = now
        r.elapse(t-stamp)
        guard r.tap(i) else { return }
        stamp = t
        feedback.play(.flip,profile.preferences)
        var p = profile
        p.round = r
        commit(p,error:r.phase == .revealing && r.matched.count == r.n-1 ? .final : .write) { [weak self] in
            guard let self else { return }
            if self.panel == nil && self.page != .board { self.page = .pause }
            self.stamp = self.now
            self.announce(r.label(i,columns:columns))
        }
    }

    func tick() {
        guard page == .board, panel == nil, active, var r = profile.round else { return }
        let t = now
        if waitingForSpeech && !UIAccessibility.isVoiceOverRunning { waitingForSpeech = false }
        let oldSeconds = r.seconds
        r.elapse(t-stamp)
        if r.phase == .live {
            if r.seconds != oldSeconds {
                profile.round = r
                stamp = t
                if t-lastSnapshot >= 5 {
                    lastSnapshot = t
                    commit(profile) { [weak self] in self?.stamp = ProcessInfo.processInfo.systemUptime }
                }
            }
            return
        }
        guard r.remaining <= 0, !waitingForSpeech else { return }
        stamp = t
        var p = profile
        if r.complete {
            p.finish()
            commit(p,error:.final) { [weak self] in
                guard let self else { return }
                self.page = .results
                self.feedback.play(.clear,self.profile.preferences)
            }
            return
        }
        r.advance()
        p.round = r
        commit(p,error:r.complete ? .final : .write) { [weak self] in
            guard let self else { return }
            self.stamp = self.now
            switch r.phase {
            case .miss:
                self.feedback.play(.miss,self.profile.preferences)
                self.speakMiss(r)
            case .hit:
                self.feedback.play(.hit,self.profile.preferences)
                self.announce(r.config.duo ? "Match! Player \(r.turn+1) scores. \(r.score[0]) to \(r.score[1])." : "Match! \(r.progress).")
            case .live:
                if r.config.duo { self.announce("Player \(r.turn+1), your turn.") }
            default: break
            }
        }
    }
    private func announce(_ text:String) {
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification:.announcement,argument:text) }
    }
    private func speakMiss(_ r:Round) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        spoken = r.selected.map { r.label($0,columns:boardColumns) }.joined(separator:" ") + " No match."
        waitingForSpeech = true
        announce(spoken)
    }
    func speechEnded(_ note:Notification) {
        guard waitingForSpeech, note.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String == spoken else { return }
        if note.userInfo?[UIAccessibility.announcementWasSuccessfulUserInfoKey] as? Bool == true {
            waitingForSpeech = false
        } else if page == .board && active { announce(spoken) }
    }
}
