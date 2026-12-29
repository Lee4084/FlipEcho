import SwiftUI

struct Setup:View {
    @EnvironmentObject var game:Game
    var body:some View {
        let c = game.config
        VStack(spacing:0) {
            Header(c.players) { game.home() }
            HStack {
                Ink("Game Mode",21,.white,"Heavy")
                Spacer()
                Button { game.help() } label: {
                    HStack(spacing:4) { Ink("Help",15,.gold); Glyph("next",15,.gold) }
                        .frame(minWidth:65,minHeight:50)
                }
            }.padding(.top,5).padding(.bottom,3)
            VStack(spacing:9) {
                ForEach(Mode.allCases,id:\.self) { mode in
                    Button { game.config.mode = mode } label: {
                        ModeRow(mode:mode,theme:c.theme,on:c.mode == mode)
                    }
                }
            }
            ChallengeEntry(action:game.challenge).padding(.top,12)
            Ink("Difficulty",21,.white,"Heavy").left().padding(.top,17).padding(.bottom,10)
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:12) {
                ForEach(Level.allCases,id:\.self) { level in
                    Button { game.config.level = level } label: {
                        DifficultyTile(level:level,on:c.level == level)
                    }
                }
            }
            HStack {
                Glyph("cards",24,.pale)
                Ink(c.theme.name,16,.pale)
            }.left().padding(.leading,4).frame(height:50)
            Key("Start Game",.yellow,57,22) { game.requestGame() }
        }.padding(.horizontal,17)
    }
}

struct ModeRow:View {
    let mode:Mode
    let theme:Theme
    let on:Bool
    var body:some View {
        let fg:Color = on ? .ink : .white
        HStack(spacing:16) {
            Twin(mode:mode,theme:theme,width:41)
            VStack(alignment:.leading,spacing:3) {
                HStack {
                    Ink(mode.name,20,fg,"Heavy")
                    Spacer()
                    Check(on:on)
                }
                Ink(mode == .numbers ? "Match the numbers.\nIgnore the symbols." : mode == .quantities ? "Match the number to\nthe symbol count." : mode.rule,14,fg,"DemiBold",lines:2)
                    .multilineTextAlignment(.leading).frame(height:39,alignment:.topLeading)
            }
        }.padding(.horizontal,15).frame(height:80).slab(on)
    }
}
struct DifficultyTile:View {
    let level:Level
    let on:Bool
    var body:some View {
        VStack(alignment:.leading,spacing:2) {
            HStack {
                Ink(level.name,18,on ? .ink : .white,"Heavy")
                Spacer(minLength:0)
                Check(on:on)
            }
            Ink("\(level.count) pairs, \(level.count*2) cards",14,on ? .ink : .pale,"DemiBold")
        }.padding(.horizontal,14).frame(height:70).slab(on)
    }
}
