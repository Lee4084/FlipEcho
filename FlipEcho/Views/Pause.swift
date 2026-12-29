import SwiftUI

struct Pause:View {
    @EnvironmentObject var game:Game
    let r:Round
    var body:some View {
        VStack(spacing:0) {
            Glyph("pause",71,.gold)
            Shout("Paused",50).padding(.top,6)
            Ink("\(r.config.players)  /  \(r.config.detail)",17).padding(.top,17)
            Ink(r.n > 24 ? "Both themes" : r.config.theme.name,16,.pale).padding(.top,5)
            VStack(spacing:14) {
                Ink(r.fullProgress,18)
                PairProgress(r:r)
            }.padding(.horizontal,23).frame(width:326,height:98).slab().padding(.top,40)
            Key("Resume",.yellow,64,24) { game.resume() }.padding(.top,63)
            Key("Restart",.snow,59,20) { game.panel = .restart }.padding(.top,23)
            Key("Save and Go Home",.blue,59,19) { game.saveHome() }.padding(.top,21)
        }.frame(width:336)
    }
}
