import SwiftUI

extension Mode {
    var badgeColor:Color { [Color.gold, Color(0x61E9FF), Color(0xFF95CF)][rawValue] }
}
struct RuleMark:View {
    let mode:Mode
    let size:CGFloat
    var body:some View {
        Text(verbatim:String(mode.name.prefix(1)))
            .font(.custom("AvenirNext-Heavy",fixedSize:size*0.74))
            .foregroundColor(.ink)
            .frame(width:size*1.15,height:size)
            .background(mode.badgeColor,in:RoundedRectangle(cornerRadius:size*0.28))
            .overlay(RoundedRectangle(cornerRadius:size*0.28).stroke(Color.ink,lineWidth:max(1,size/12)))
            .accessibilityHidden(true)
    }
}

struct ChallengeEntry:View {
    @EnvironmentObject var game:Game
    let action:()->Void
    var body:some View {
        let cleared = game.profile.cleared(game.config.duo)
        Button(action:action) {
            HStack(spacing:12) {
                Glyph("trophy",32,.gold)
                VStack(alignment:.leading,spacing:1) {
                    Ink("Challenge",21,.white,"HeavyItalic")
                    Ink("Mixed pairs  ·  6–64 cards",14,.pale)
                }
                Spacer(minLength:2)
                Ink("\(cleared)/\(Challenge.last)",16,.gold,"Heavy")
                Glyph("next",16,.gold)
            }.padding(.horizontal,16).frame(height:65)
        }.buttonStyle(ActionKeyStyle(finish:.blue,slant:9))
        .accessibilityIdentifier("challenge-entry")
    }
}

struct ChallengePicker:View {
    @EnvironmentObject var game:Game
    var body:some View {
        let c = game.config
        let stage = c.stage ?? 1
        let cleared = game.profile.cleared(c.duo)
        VStack(spacing:0) {
            Header("Challenge",back:game.backToSetup)
            HStack {
                Ink(c.players,19,.white,"Heavy")
                Spacer()
                Button { game.showDemo(c,replay:true) } label: {
                    HStack { Glyph("help",19,.gold); Ink("How to play",16,.gold) }.frame(height:48)
                }
            }.padding(.top,7)
            VStack(spacing:10) {
                HStack {
                    Ink("Stages cleared",16,.white,"Heavy")
                    Spacer()
                    Ink("\(cleared) / \(Challenge.last)",18,.gold,"HeavyItalic")
                }
                GeometryReader { g in
                    Capsule().fill(Color(0x334F92))
                    Capsule().fill(Finish.yellow.fill).frame(width:g.size.width*CGFloat(cleared)/CGFloat(Challenge.last))
                }.frame(height:7)
            }.padding(.horizontal,16).frame(height:75).slab()
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:9),count:5),spacing:10) {
                ForEach(1...Challenge.last,id:\.self) { i in
                    stageTile(i,cleared:cleared,selected:i == stage)
                }
            }.padding(.top,18)
            HStack {
                Ink("Stage \(stage)",23,.gold,"HeavyItalic")
                Spacer()
                Ink("\(c.pairCount) pairs  ·  \(c.pairCount*2) cards",17)
            }.padding(.top,22)
            HStack {
                Ink(c.pairCount > 24 ? "Both themes" : c.theme.name,14,.pale)
                Spacer()
                if !c.duo, let best = game.profile.best[c.key] {
                    Ink("Best: \(amount(best.attempts,"attempt")) · \(clockText(best.seconds))",14,.gold)
                } else {
                    Ink("All three rules",14,.pale)
                }
            }.padding(.top,6)
            Key("Start Stage \(stage)",.yellow,57,22) { game.requestGame() }.padding(.top,24)
                .accessibilityIdentifier("start-stage")
        }.padding(.horizontal,17)
    }
    func stageTile(_ i:Int,cleared:Int,selected:Bool) -> some View {
        let locked = i > cleared + 1
        let done = i <= cleared
        let fg:Color = selected ? .ink : locked ? .pale : .white
        return Button {
            if !locked { game.config.stage = i }
        } label: {
            VStack(spacing:0) {
                Ink(String(i),23,fg,"HeavyItalic")
                if locked {
                    Image(systemName:"lock.fill").font(.system(size:11,weight:.bold)).foregroundColor(.pale)
                } else if done {
                    Glyph("check",13,selected ? .ink : .good)
                } else {
                    Ink("PLAY",10,selected ? .ink : .gold,"Heavy")
                }
            }.frame(maxWidth:.infinity).frame(height:53)
                .background((selected ? Finish.yellow : .well).fill,in:RoundedRectangle(cornerRadius:12))
                .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(selected ? .white : done ? .good : Color(0x3657A0),lineWidth:1.2))
                .background(RoundedRectangle(cornerRadius:12).fill(Color.ink).offset(y:4))
        }.disabled(locked).accessibilityLabel("Stage \(i), \(2*i+4) cards. \(locked ? "Locked" : done ? "Cleared" : "Available")")
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("stage-\(i)")
    }
}

struct ChallengeGuide:View {
    @EnvironmentObject var game:Game
    var body:some View {
        let c = game.demo
        VStack(spacing:0) {
            Header("Challenge") { game.page = game.demoSource }
            Ink("Start with the same letter.",21,.gold,"HeavyItalic").padding(.top,26)
            Ink("Then use its rule. Different letters never match.",15,.white,"DemiBold",lines:2)
                .multilineTextAlignment(.center).padding(.top,7)
            VStack(spacing:12) {
                ForEach(Mode.allCases,id:\.self) { mode in
                    HStack(spacing:9) {
                        ForEach(0..<2,id:\.self) { i in
                            Face(card:Card(8*mode.rawValue+2,mode == .classic ? 0 : i),config:c)
                                .frame(width:59,height:81)
                        }
                        VStack(alignment:.leading,spacing:5) {
                            Ink(mode.name,19,mode.badgeColor,"Heavy")
                            Ink(mode.rule,15,.white,"DemiBold",lines:3)
                                .multilineTextAlignment(.leading)
                        }.left().padding(.leading,5)
                    }.padding(.horizontal,14).frame(height:111).slab()
                    .accessibilityElement(children:.ignore).accessibilityLabel("\(String(mode.name.prefix(1))), \(mode.name). \(mode.rule)")
                }
            }.padding(.top,22)
            Ink(c.duo ? "Match to score and go again. Miss to pass the turn. The next stage starts with the other player." : "Clear the board to unlock the next stage. Each stage adds two cards, up to 64.",16,.pale,"DemiBold",lines:4)
                .multilineTextAlignment(.center).frame(height:103)
            Key(game.review ? "Got It" : "Start Stage \(c.stage ?? 1)",.yellow,57,22) { game.finishDemo() }
        }.padding(.horizontal,17)
    }
}

struct ChallengeBoard:View {
    @EnvironmentObject var game:Game
    let r:Round
    let message:String
    var selectedCard:Card? {
        guard r.phase == .live, let i = r.selected.first else { return nil }
        return r.cards[i]
    }
    var body:some View {
        GeometryReader { g in
            let area = GridLayout.challengeArea(g.size,duo:r.config.duo)
            let scale = area.scale
            let width = area.width
            let header = 108*scale
            let foot = (r.config.duo ? 44 : 70)*scale
            VStack(spacing:6) {
                top.frame(width:width/scale,height:108)
                    .scaleEffect(scale).frame(width:width,height:header)
                CardGrid(round:r).frame(width:width,height:area.height)
                bottom.frame(width:width/scale,height:foot/scale)
                    .scaleEffect(scale).frame(width:width,height:foot)
            }.frame(maxWidth:.infinity)
        }
    }

    var top:some View {
        VStack(spacing:5) {
            HStack(spacing:8) {
                VStack(alignment:.leading,spacing:0) {
                    Shout("Challenge",25)
                    Ink("\(r.config.players)  /  \(r.config.stageName) of \(Challenge.last)",14,.gold,"Heavy")
                }
                Spacer(minLength:2)
                Button { game.pause() } label: {
                    Glyph("pause",23,.ink).frame(width:46,height:44)
                        .background(Finish.snow.fill,in:RoundedRectangle(cornerRadius:12))
                        .background(RoundedRectangle(cornerRadius:12).fill(Color.ink).offset(y:3))
                }.accessibilityLabel("Pause")
            }.frame(height:48)
            HStack(spacing:8) {
                if r.config.duo {
                    ForEach(0...1,id:\.self) { player in
                        let on = r.turn == player
                        HStack(spacing:4) {
                            Ink("P\(player+1)",15,on ? .ink : .white,"Heavy")
                            Ink(String(r.score[player]),21,on ? .ink : .gold,"HeavyItalic")
                        }.padding(.horizontal,9).frame(height:33)
                            .background((on ? Finish.yellow : .well).fill,in:RoundedRectangle(cornerRadius:9))
                            .accessibilityElement(children:.ignore)
                            .accessibilityLabel("Player \(player+1), \(amount(r.score[player],"point"))")
                            .accessibilityAddTraits(on ? .isSelected : [])
                    }
                    Spacer(minLength:0)
                } else {
                    Ink("\(r.n-r.matched.count) left",16,.gold)
                    Spacer()
                }
                Ink("\(r.matched.count) of \(r.n) pairs",16,.white,"Heavy")
            }.frame(height:33)
            PairProgress(r:r)
        }.padding(.horizontal,7)
    }

    var bottom:some View {
        VStack(spacing:3) {
            if let card = selectedCard {
                let rule = card.rule(r.config)
                let hint = rule == .classic ? "Match the \(card.name(r.config))." : rule.rule
                HStack(spacing:7) {
                    RuleMark(mode:rule,size:21)
                    Ink(hint,16,rule.badgeColor,"Heavy")
                }.frame(height:32)
            } else {
                let miss = r.phase == .miss || r.phase == .closing
                Ink(message,21,miss ? .miss : r.phase == .hit ? .good : .gold,"HeavyItalic").frame(height:32)
            }
            if !r.config.duo {
                HStack {
                    Ink("\(amount(r.attempts,"attempt"))",14,.pale)
                    Spacer(minLength:3)
                    Ink(amount(r.flips,"flip"),14,.pale)
                    Spacer(minLength:3)
                    Ink(clockText(r.seconds),16,.white,"Heavy")
                }.padding(.horizontal,14).frame(height:33)
                    .background(Color.ink,in:RoundedRectangle(cornerRadius:11))
            }
        }.padding(.horizontal,4)
    }
}
