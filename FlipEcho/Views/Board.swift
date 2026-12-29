import SwiftUI

struct PairProgress:View {
    let r:Round
    var body:some View {
        HStack(spacing:r.n > 16 ? 2 : 5) {
            ForEach(0..<r.n,id:\.self) { i in
                Capsule().fill(i < r.matched.count ? Color.gold : Color(0x3655A6))
            }
        }.frame(height:7).accessibilityHidden(true)
    }
}
struct ScoreStrip:View {
    let r:Round
    var body:some View {
        if r.config.duo {
            HStack(spacing:8) {
                ForEach(0..<2,id:\.self) { i in
                    let on = r.turn == i
                    let fg:Color = on ? .ink : .white
                    HStack(spacing:6) {
                        Glyph("solo",22,fg)
                        Ink("Player \(i+1)",17,fg,"Heavy")
                        Spacer(minLength:0)
                        Ink("\(r.score[i])",36,fg,"HeavyItalic")
                    }.padding(.leading,11).padding(.trailing,18)
                    .frame(maxWidth:.infinity).frame(height:62)
                    .background((on ? Finish.yellow : .well).fill,in:RoundedRectangle(cornerRadius:13))
                    .background(RoundedRectangle(cornerRadius:13).fill(Color.ink).offset(y:4))
                    .accessibilityElement(children:.combine)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }.frame(height:66,alignment:.top)
        } else {
            VStack(spacing:8) {
                HStack {
                    Ink(r.progress,18,.white,"Heavy")
                    Spacer(minLength:4)
                    Ink("\(r.n-r.matched.count) left",16,.gold)
                }
                PairProgress(r:r)
            }.padding(.horizontal,17).frame(height:66)
                .background(Finish.well.fill,in:RoundedRectangle(cornerRadius:16))
        }
    }
}
struct Totals: View {
    let r:Round
    var result = false
    var body:some View {
        HStack(spacing:0) {
            stat(result ? "Pairs" : "Attempts",String(result ? r.n : r.attempts))
            if !result { divider }
            stat("Flips",String(r.flips))
            if !result { divider }
            stat("Time",clockText(r.seconds))
        }
    }
    var divider:some View { Color(0x203D8B).frame(width:1.5,height:36) }
    func stat(_ label:String,_ value:String) -> some View {
        VStack(spacing:1) {
            Ink(label,14,.pale,"DemiBold")
            Ink(value,value.count > 5 ? 18 : (result ? 24 : 26),.white,"Heavy").monospacedDigit()
        }.frame(maxWidth:.infinity).accessibilityElement(children:.combine)
    }
}

struct Board:View {
    @EnvironmentObject var game:Game
    @Environment(\.sizeCategory) var category
    let r:Round
    var message:String {
        switch r.phase {
        case .miss,.closing: return "No Match"
        case .revealing: return "Two cards up"
        case .hit: return r.config.duo && !r.complete ? "Match! Go again." : "Match"
        case .live: return r.config.duo ? "Player \(r.turn+1), your turn." : (r.selected.isEmpty ? "Flip a card." : "Find its match.")
        }
    }
    var top:some View {
        VStack(alignment:.leading,spacing:0) {
            HStack(alignment:.top) {
                VStack(alignment:.leading,spacing:0) {
                    Shout(r.config.mode.name,30)
                    Ink("\(r.config.players)  /  \(r.config.level.name)",15,.gold,"Heavy")
                }
                Spacer(minLength:4)
                Button { game.pause() } label: {
                    Glyph("pause",27,.ink).frame(width:54,height:54)
                        .background(Finish.snow.fill,in:RoundedRectangle(cornerRadius:14))
                        .background(RoundedRectangle(cornerRadius:14).fill(Color.ink).offset(y:3))
                }.accessibilityLabel("Pause")
            }
            Ink(r.config.mode.rule,16,.white,"Bold",lines:2).padding(.top,4)
            ScoreStrip(r:r).padding(.top,11)
        }
    }
    var bottom:some View {
        let bad = r.phase == .miss || r.phase == .closing
        let color:Color = bad ? Color(0xFFB3AA) : r.phase == .hit ? .good : r.phase == .revealing ? Color(0x66DFFF) : .gold
        return VStack(spacing:12) {
            HStack(spacing:12) {
                if bad || r.phase == .hit { Glyph(bad ? "cross" : "check",25,color) }
                Ink(message,r.phase == .revealing ? 22 : 25,color,"HeavyItalic")
            }.frame(height:40)
            Group {
                if r.config.duo {
                    VStack(spacing:6) {
                        Ink(r.fullProgress,17)
                        PairProgress(r:r)
                    }.padding(.horizontal,22).frame(height:61)
                } else { Totals(r:r).frame(height:75) }
            }.background(Color.ink,in:RoundedRectangle(cornerRadius:15))
        }
    }
    var body:some View {
        GeometryReader { g in
            let w = g.size.width
            let h = g.size.height
            if r.config.isChallenge {
                ChallengeBoard(r:r,message:message)
            } else if w > h && w >= 500 {
                let scale = min(1.24,max(0.82,min(w*0.42/356,h/345)))
                HStack(spacing:w*0.05) {
                    VStack(spacing:max(14,min(265,h/scale-364))) {
                        top
                        bottom
                    }.frame(width:356).scaleEffect(scale).frame(width:356*scale)
                    CardGrid(round:r).padding(.vertical,min(28,h*0.04))
                }.padding(.horizontal,w*0.038)
            } else {
                let k = min(1.7,w/390,max(0.81,h/660))
                let width = min(w-24,356*k)
                let scale = width/356
                let head:CGFloat = category >= .extraExtraLarge ? 216 : 170
                let foot:CGFloat = 127
                let available = h/scale-head-foot
                let space = max(4,min(14,(available-220)/3))
                VStack(spacing:space) {
                    top.frame(width:356,height:head,alignment:.bottom)
                    CardGrid(round:r).frame(width:358,height:max(195,available-space*2))
                    bottom.frame(width:356,height:foot,alignment:.top)
                }.frame(width:358,height:h/scale)
                    .scaleEffect(scale).frame(width:w,height:h)
            }
        }.accessibilityAction(.escape) { game.pause() }
    }
}
