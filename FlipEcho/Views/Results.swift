import SwiftUI

struct Results:View {
    @EnvironmentObject var game:Game
    let result:Result
    var r:Round { result.round }
    var headline:String {
        guard !r.config.duo, let stage = r.config.stage else { return result.title }
        return stage == Challenge.last ? "All Clear!" : "Stage Clear!"
    }
    var body:some View {
        VStack(spacing:0) {
            Image(result.title == "Tie" ? "Medal1" : "Medal0").resizable()
                .frame(width:390,height:204).accessibilityHidden(true)
            Shout(headline,headline.count > 10 ? 35 : 46,.gold)
                .padding(.horizontal,13).frame(height:70)
            Ink("\(r.config.detail)  ·  \(r.n > 24 ? "Both themes" : r.config.theme.name)",15,.pale)
                .padding(.horizontal,13).frame(height:33)
            Group {
                if r.config.duo { versus } else { solo }
            }.frame(height:297)
            if let stage = r.config.stage, stage < Challenge.last {
                Key("Next Stage  ·  \(stage+1)",.yellow,57,22) {
                    if let next = r.nextStage() { game.launch(next) }
                }.padding(.horizontal,19)
            } else {
                Key("Play Again",.yellow,57,22) { game.launch(r.rematch()) }.padding(.horizontal,19)
            }
            HStack(spacing:12) {
                if let stage = r.config.stage, stage < Challenge.last {
                    Key("Replay",.snow,51,20) { game.launch(r.rematch()) }
                }
                Key("Home",.snow,51,20) { game.home() }
            }.padding(.horizontal,19).padding(.top,18)
        }
    }
    var solo:some View {
        VStack(spacing:13) {
            VStack(spacing:0) {
                Ink(amount(r.attempts,"attempt"),35,.white,"HeavyItalic").frame(height:50)
                Ink(result.comparison,result.comparison.count > 36 ? 14 : 16,.gold,lines:2)
                    .multilineTextAlignment(.center).padding(.horizontal,7).frame(height:34)
                Group {
                    if let previous = result.previous {
                        Ink("\(result.improved ? "Previous best" : "Best")  ·  \(amount(previous.attempts,"attempt"))  ·  \(clockText(previous.seconds))",14,.pale,"DemiBold")
                    }
                }.frame(height:22)
                Totals(r:r,result:true).padding(.top,8)
            }.frame(width:350,height:199).slab()
            HStack(spacing:9) {
                ForEach(0..<3,id:\.self) { i in
                    Glyph("star",i == 1 ? 58 : 45,i < r.stars ? .gold : Color(0x4660A7))
                        .offset(y:i == 1 ? -6 : 5)
                }
            }.accessibilityElement(children:.ignore).accessibilityLabel(amount(r.stars,"star"))
        }
    }
    var versus:some View {
        VStack(spacing:48) {
            HStack(spacing:12) {
                ForEach(0..<2,id:\.self) { i in
                    let win = r.score[i] > r.score[1-i]
                    VStack(spacing:0) {
                        Ink("Player \(i+1)",21,win ? .ink : .white)
                        Ink("\(r.score[i])",66,win ? .ink : .gold,"HeavyItalic")
                    }.frame(width:166,height:137).slab(win)
                        .accessibilityElement(children:.combine)
                }
            }
            Ink(r.config.stage == Challenge.last ? "All 30 stages cleared!" : "Player \(2-r.starter) starts the next game.",19)
        }.padding(.bottom,32)
    }
}
