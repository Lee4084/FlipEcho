import SwiftUI

struct Home: View {
    @EnvironmentObject var game:Game
    var body:some View {
        let saved = game.profile.round
        ZStack {
            Image("Wordmark").resizable().frame(width:390,height:172)
                .position(x:195,y:128).accessibilityLabel("FlipEcho")
            Image("HeroFan").resizable().scaledToFit().frame(width:438,height:324)
                .position(x:195,y:saved == nil ? 368 : 348).accessibilityHidden(true)
            if let r = saved {
                Ink("\(r.config.players)  ·  \(r.config.stageName)  ·  \(r.progress)",15)
                    .padding(.horizontal,8).frame(width:328,height:42)
                    .background(Color.ink,in:RoundedRectangle(cornerRadius:18))
                    .position(x:195,y:515)
                Key("Continue",.yellow,62,26) { game.resume() }.frame(width:346).position(x:195,y:579)
                Key("New Game",.snow,52) { game.panel = .choose }.frame(width:346).position(x:195,y:652)
            } else {
                HStack(spacing:4) {
                    Key("Solo",.yellow,117,27,icon:"solo") { game.setup(false) }
                    Key("Two Players",.snow,117,22,icon:"duo") { game.setup(true) }
                }.frame(width:366).position(x:195,y:613.5)
            }
            HStack(spacing:0) {
                link("My Records","trophy") {
                    game.config = game.profile.preferences.setup(false)
                    game.page = .records
                }
                link("Help","help") { game.help() }
                link("Settings","gear") { game.page = .settings }
            }.frame(width:360).position(x:195,y:754)
        }.frame(width:390,height:844).clipped()
    }
    func link(_ name:String,_ icon:String,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            VStack(spacing:12) {
                Glyph(icon,43)
                Ink(name,17,.white,"Heavy")
            }.frame(width:120,height:92).contentShape(Rectangle())
        }
    }
}
