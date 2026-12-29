import SwiftUI

struct Records:View {
    @EnvironmentObject var game:Game
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            Header("My Records") { game.home() }
            Ink("Games Completed",21,.white,"Heavy").padding(.top,21)
            HStack(spacing:10) {
                ForEach(0..<2,id:\.self) { i in
                    HStack(spacing:11) {
                        Glyph(i == 0 ? "solo" : "duo",31,.gold)
                        VStack(alignment:.leading,spacing:0) {
                            Ink(i == 0 ? "Solo" : "Two Players",15,.pale)
                            Ink("\(game.profile.counts[i])",28,.white,"Heavy")
                        }
                    }.left().padding(.horizontal,15).frame(height:85).slab()
                }
            }.padding(.top,11)
            HStack {
                Ink("Personal Best",21,.white,"Heavy")
                Spacer()
                Ink("Solo",16,.gold)
            }.padding(.top,26)
            Ink("Mode",15,.pale).padding(.top,14)
            segment(Mode.allCases.map(\.name),game.config.mode.rawValue) { game.config.mode = Mode.allCases[$0] }
            Ink("Theme",15,.pale).padding(.top,4)
            segment(Theme.allCases.map(\.name),game.config.theme.rawValue) { game.config.theme = Theme.allCases[$0] }
            HStack {
                Ink("Difficulty",15,.pale)
                Spacer()
                Ink("Tap a row to play",14,.pale,"DemiBold")
            }.padding(.top,20).padding(.bottom,10)
            VStack(spacing:12) {
                ForEach(Level.allCases,id:\.self) { l in
                    let c = Config(mode:game.config.mode,level:l,theme:game.config.theme)
                    let best = game.profile.best[c.key]
                    Button {
                        game.config = c
                        game.requestGame()
                    } label: {
                        HStack(spacing:12) {
                            Ink(l.name,18,.white,"Heavy")
                            Spacer(minLength:0)
                            Ink(best.map { amount($0.attempts,"attempt") + "  ·  " + clockText($0.seconds) } ?? "Not Played",15,best == nil ? .pale : .white)
                            Glyph("next",16,.gold)
                        }.padding(.horizontal,16).frame(height:57).slab()
                    }
                }
            }
        }.padding(.horizontal,17)
    }
    func segment(_ options:[String],_ current:Int,_ choose:@escaping(Int)->Void) -> some View {
        HStack(spacing:0) {
            ForEach(options.indices,id:\.self) { i in
                Button { choose(i) } label: {
                    Ink(options[i],15,i == current ? .ink : .white,"Heavy")
                        .padding(.horizontal,3).frame(maxWidth:.infinity).frame(height:45)
                        .background(Finish.yellow.fill.opacity(i == current ? 1 : 0),in:RoundedRectangle(cornerRadius:11))
                        .contentShape(Rectangle())
                }.accessibilityAddTraits(i == current ? .isSelected : [])
            }
        }.padding(2).background(Color.ink,in:RoundedRectangle(cornerRadius:13)).padding(.top,4)
    }
}
