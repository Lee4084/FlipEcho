import SwiftUI

extension Panel {
    typealias Copy = (title:String,body:String,primary:String,other:String,icon:String)
    var copy:Copy {
        switch self {
        case .choose: return ("New Game","","Solo","Two Players","cards")
        case .lost: return ("This game could not\nbe restored.","Your records and preferences\nare still available.","New Game","","cards")
        case .replace: return ("Replace the current game?","Starting a new game will replace\nyour saved progress.","Replace","Cancel","warning")
        case .restart: return ("Restart this game?","Keep settings, reshuffle,\nand start over.","Restart","Cancel","retry")
        case .reset: return ("Reset all records?","Clear game counts and personal\nbests. Keep your current game\nand preferences.","Reset Records","Cancel","warning")
        case .write: return ("Progress not saved.","Try again.","Retry","","warning")
        case .final: return ("Result not saved.","Try again.","Retry","","warning")
        case .resetError: return ("Reset failed.","Try again.","Retry","Cancel","warning")
        case .cleared: return ("Records reset","","Done","","check")
        case .support: return ("Contact Support","Support details are unavailable.\nPlease try again later.","Close","","mail")
        case .link: return ("Link unavailable.","Please try again later.","Close","","shield")
        case .unavailable: return ("Link unavailable.","You can copy the contact details.","Copy Contact Details","Close","mail")
        case .copied: return ("Copied","","Done","","check")
        }
    }
}
struct ConfirmationPanel:View {
    @EnvironmentObject var game:Game
    @AccessibilityFocusState var focus:Bool
    let kind:Panel
    var copy:Panel.Copy { kind.copy }
    var destructive:Bool { [.reset,.restart,.replace].contains(kind) }
    var body:some View {
        ZStack {
            Color(0x020724).opacity(0.78).ignoresSafeArea()
            ViewThatFitsCompat {
                VStack(spacing:0) {
                    Ink(copy.title,copy.title.count > 22 ? 20 : 23,.ink,"HeavyItalic",lines:2)
                        .accessibilityFocused($focus).padding(.top,55)
                    if !copy.body.isEmpty {
                        Ink(copy.body,16,.ink,"DemiBold",lines:nil)
                            .lineSpacing(2).fixedSize(horizontal:false,vertical:true).padding(.top,11)
                    }
                    Key(copy.primary,destructive ? .red : .yellow,51,18,action:perform).padding(.top,26)
                    if !copy.other.isEmpty {
                        Key(copy.other,.snow,50,18) {
                            if kind == .choose { game.setup(true) } else { game.cancel() }
                        }.padding(.top,18)
                    }
                }.multilineTextAlignment(.center).padding(.horizontal,20).padding(.bottom,33)
                    .frame(maxWidth:350)
                    .background(Finish.snow.fill,in:RoundedRectangle(cornerRadius:24))
                    .background(RoundedRectangle(cornerRadius:24).fill(Color.ink).offset(y:9))
                    .overlay(alignment:.top) {
                        Circle().fill(destructive ? Color(0xFF5260) : .gold)
                            .overlay(Circle().strokeBorder(Color.ink,lineWidth:6))
                            .overlay(Glyph(copy.icon,36,.ink))
                            .frame(width:78,height:78).offset(y:-30)
                    }
                    .overlay(alignment:.topTrailing) {
                        if kind == .choose {
                            Button { game.cancel() } label: {
                                Glyph("cross",20).frame(width:44,height:44).background(Color.ink,in:Circle())
                            }.padding(.trailing,10).padding(.top,4).accessibilityLabel("Close")
                        }
                    }.padding(.horizontal,12).padding(.vertical,32)
            }
        }.buttonStyle(.plain).accessibilityAddTraits(.isModal)
            .onAppear { focus = true }
    }
    func perform() {
        switch kind {
        case .choose: game.setup(false)
        case .lost: game.panel = .choose
        case .replace: game.launch()
        case .restart:
            if let r = game.profile.round { game.launch(r.rematch(restart:true)) }
        case .reset: game.reset()
        case .resetError,.write,.final: game.retry()
        case .unavailable:
            guard let email = Publisher.email else { game.panel = .support; return }
            UIPasteboard.general.string = email
            if UIPasteboard.general.string == email { game.panel = .copied }
        default: game.cancel()
        }
    }
}

struct ViewThatFitsCompat<Content:View>:View {
    @ViewBuilder var content:()->Content
    var body:some View {
        GeometryReader { g in
            ScrollView(showsIndicators:false) {
                content().frame(maxWidth:.infinity).frame(minHeight:g.size.height)
            }
        }
    }
}
