import SwiftUI
import Combine

struct ContentView: View {
    @ObservedObject var game:Game
    @Environment(\.sizeCategory) var category
    @Environment(\.scenePhase) var phase
    private let pulse = Timer.publish(every:1.0/60,on:.main,in:.common).autoconnect()
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.ink.ignoresSafeArea()
                if let r = game.profile.round, game.page == .board {
                    StageBackground().ignoresSafeArea()
                    if game.active && game.panel == nil {
                        Board(r:r).padding(.vertical,geo.size.height > 720 ? 6 : 2)
                    } else if game.panel == .final {
                        VStack {
                            Shout(r.config.detail,26)
                            Ink(r.fullProgress,18)
                            Spacer()
                            Totals(r:r)
                        }.padding(.vertical,70)
                    }
                } else {
                    menus(geo)
                }
            }.buttonStyle(.plain)
                .accessibilityHidden(game.panel != nil)
                .allowsHitTesting(game.panel == nil)
                .overlay {
                    if let panel = game.panel {
                        let scale = min(1.4,max(1,min(geo.size.width/390,geo.size.height/460)))
                        ConfirmationPanel(kind:panel)
                            .frame(width:geo.size.width/scale,height:geo.size.height/scale)
                            .scaleEffect(scale).id(panel)
                    }
                }
        }
        .environmentObject(game)
        .environment(\.locale, Locale(identifier:"en_US"))
        .environment(\.layoutDirection,.leftToRight)
        .preferredColorScheme(.dark)
        .onReceive(pulse) { _ in game.tick() }
        .onReceive(NotificationCenter.default.publisher(for:UIApplication.willResignActiveNotification)) { _ in game.deactivate() }
        .onReceive(NotificationCenter.default.publisher(for:UIAccessibility.announcementDidFinishNotification)) { game.speechEnded($0) }
        .onChange(of:phase) { state in
            if state == .active { game.active = true }
            else { game.deactivate() }
        }
    }

    func menus(_ g:GeometryProxy) -> some View {
        let inset = g.safeAreaInsets
        let w = g.size.width
        let h = g.size.height + inset.top + inset.bottom
        let pad = w > 615 && h > 690
        let k = pad ? min(1.4,(w-40)/390,(h-24)/820) : min(1.14,w/390)
        let largeMenu = category >= .extraExtraLarge && ![Page.home,.pause,.results].contains(game.page)
        let designH = largeMenu ? (category.isAccessibilityCategory ? 1290 : 980) : (pad ? 820 : max(h/k,844))
        let topInset = pad ? 0 : max(0,inset.top/k-46)
        let height = (designH + topInset)*k
        let viewport = pad ? 820*k : h
        return ZStack {
            Image("Tablet").resizable().accessibilityHidden(true)
            ScrollView(.vertical,showsIndicators:false) {
                ZStack(alignment:.top) {
                    StageBackground(home:game.page == .home)
                    Group {
                        if #available(iOS 16.0, *) {
                            NavigationStack {
                                ZStack { StageBackground(home:game.page == .home); screen }.toolbar(.hidden,for:.navigationBar)
                            }.background(Color.clear)
                        } else { screen }
                    }.frame(width:390,height:designH)
                        .padding(.top,topInset)
                }.frame(width:390,height:designH+topInset)
                    .scaleEffect(k,anchor:.top)
                    .frame(width:390*k,height:height,alignment:.top)
                    .padding(.bottom,height > viewport+2 ? inset.bottom : 0)
            }.frame(width:390*k,height:viewport)
                .clipShape(RoundedRectangle(cornerRadius:pad ? 34 : 0))
                .overlay(RoundedRectangle(cornerRadius:pad ? 42 : 0).stroke(Color.ink,lineWidth:pad ? 10 : 0))
                .id(game.page)
        }.frame(width:w,height:h)
            .position(x:w/2,y:h/2-inset.top)
    }
    @ViewBuilder var screen:some View {
        Group {
            switch game.page {
            case .home: Home()
            case .setup: Setup()
            case .challenge: ChallengePicker()
            case .demo:
                if game.demo.isChallenge { ChallengeGuide() } else { Tutorial() }
            case .help: Help()
            case .records: Records()
            case .settings: Settings()
            case .privacy: Privacy()
            case .results:
                if let result = game.profile.result { Results(result:result) }
            case .pause:
                if let r = game.profile.round { Pause(r:r) }
            case .board: EmptyView()
            }
        }.frame(width:390).frame(maxHeight:.infinity)
    }
}
