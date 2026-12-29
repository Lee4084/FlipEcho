import SwiftUI

struct Tutorial:View {
    @EnvironmentObject var game:Game
    var body:some View {
        let c = game.demo
        let miss = game.missExample
        let rim:Rim = miss ? .miss : .hit
        VStack(spacing:0) {
            Header(c.mode.name) { game.page = game.demoSource }.padding(.horizontal,17)
            Ink(c.mode.rule,16,lines:2).multilineTextAlignment(.center)
                .padding(.horizontal,18).frame(height:88)
            ZStack {
                Image(miss ? "Flash1" : "Flash0").resizable().frame(width:390,height:185).accessibilityHidden(true)
                HStack(spacing:21) {
                    Face(card:Card(2),config:c,rim:rim).rotationEffect(.degrees(-9))
                    Face(card:Card(miss ? 1 : 2,c.mode == .classic ? 0 : 1),config:c,rim:rim)
                        .rotationEffect(.degrees(9))
                }.frame(width:275,height:178)
            }.frame(height:215)
                .accessibilityElement(children:.ignore)
                .accessibilityLabel(Card(2).name(c) + " and " + Card(miss ? 1 : 2,c.mode == .classic ? 0 : 1).name(c))
            Shout(miss ? "No Match" : "Match",40,miss ? .white : .gold).padding(.top,20)
            Ink(miss ? "Both cards turn back over." : "The pair stays face up.",18).padding(.top,14)
            Ink(miss ? "Remember where you saw them." : "Now look for another pair.",16,.pale,"DemiBold").padding(.top,5)
            ZStack {
                if c.duo {
                    VStack(spacing:3) {
                        Ink("Match to go again.",16,.gold)
                        Ink("Miss and the turn passes.")
                    }.frame(width:350,height:70).background(Color.ink,in:RoundedRectangle(cornerRadius:14))
                }
            }.frame(height:112)
            HStack {
                ForEach([false,true],id:\.self) { i in
                    Capsule().fill(i == miss ? Color.gold : Color(0x4C6EDC)).frame(width:23,height:6)
                }
            }.accessibilityHidden(true).padding(.bottom,25)
            Key(miss ? (game.review ? "Back to Help" : "Start Game") : "Next",.yellow,55) {
                if miss { game.finishDemo() } else { game.missExample = true }
            }.padding(.horizontal,18)
            Button {
                if miss { game.missExample = false } else { game.finishDemo() }
            } label: {
                Ink(miss ? "Replay Demo" : game.review ? "Back to Help" : "Skip",18)
                    .frame(width:230,height:54).contentShape(Rectangle())
            }.padding(.top,9)
        }
    }
}

struct Help:View {
    @EnvironmentObject var game:Game
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            Header("Help") { game.page = game.helpSource }
            Ink("How to play",21,.white,"Heavy").padding(.top,22)
            Ink("Flip two cards at a time. Remember their positions and find every pair.",15,.pale,"DemiBold",lines:3).padding(.top,5)
            VStack(spacing:11) {
                ForEach(Mode.allCases,id:\.self) { m in
                    let theme = game.profile.preferences.theme
                    Button {
                        game.showDemo(Config(duo:game.helpSource == .setup && game.config.duo,mode:m,theme:theme),replay:true)
                    } label: {
                        HStack(spacing:22) {
                            Twin(mode:m,theme:theme,width:32)
                            VStack(alignment:.leading,spacing:2) {
                                Ink(m.name,20)
                                Ink("Replay Demo",15,.gold)
                            }
                            Spacer()
                            Glyph("play",20,.gold)
                        }.padding(.horizontal,17).frame(height:67).slab()
                    }
                }
            }.padding(.top,18)
            Button {
                game.showDemo(Config(duo:game.helpSource == .setup && game.config.duo,theme:game.profile.preferences.theme,stage:1),replay:true)
            } label: {
                HStack {
                    Glyph("trophy",23,.gold)
                    Ink("Challenge",18)
                    Spacer()
                    Ink("How to play",15,.gold)
                    Glyph("next",15,.gold)
                }.padding(.horizontal,17).frame(height:48).slab()
            }.padding(.top,11)
            Ink("Solo",21,.white,"Heavy").padding(.top,14)
            Ink("Fewer attempts win. A faster time breaks a tie. Your stars depend on attempts only.",15,.white,"DemiBold",lines:3).padding(.top,5)
            HStack(spacing:0) {
                ForEach(0..<3,id:\.self) { i in
                    VStack {
                        HStack(spacing:1) {
                            ForEach(0..<3,id:\.self) { j in Glyph("star",21,j < 3-i ? .gold : Color(0x425592)) }
                        }
                        Ink(["Up to 1.5×","Up to 2×","Over 2×"][i],15)
                    }.frame(maxWidth:.infinity)
                    .accessibilityElement(children:.ignore)
                    .accessibilityLabel("\(amount(3-i,"star")). " + ["Up to 1.5 times","Up to twice","Over twice"][i] + " the number of pairs.")
                }
            }.frame(height:78).background(Color.ink,in:RoundedRectangle(cornerRadius:12)).padding(.top,14)
            Ink("Attempts compared with the number of pairs",13,.pale,"DemiBold").frame(maxWidth:.infinity).padding(.top,9)
            Ink("Two Players",21,.white,"Heavy").padding(.top,14)
            Ink("Match to score a point and play again. Miss and the turn passes after both cards turn back over.",15,.white,"DemiBold",lines:4).padding(.top,5)
        }.padding(.horizontal,17)
    }
}
