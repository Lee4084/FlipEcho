import SwiftUI
import UIKit

enum Publisher {
    static var policy:URL? { value("PrivacyPolicyURL").flatMap(URL.init(string:)) }
    static var email:String? { value("SupportEmail") }
    private static func value(_ key:String) -> String? {
        guard let s = Bundle.main.object(forInfoDictionaryKey:key) as? String,!s.isEmpty else { return nil }
        return s
    }
}

struct Settings:View {
    @EnvironmentObject var game:Game
    @Environment(\.openURL) var openURL
    var prefs:Preferences { game.profile.preferences }
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            Header("Settings") { game.home() }
            Ink("Theme",21,.white,"Heavy").padding(.top,21)
            Ink("Applies to new games only.",16,.pale,"DemiBold").padding(.top,4)
            HStack(spacing:10) {
                ForEach(Theme.allCases,id:\.self) { theme in
                    Button { game.settings { $0.theme = theme } } label: { preview(theme) }
                }
            }.padding(.top,13).padding(.bottom,32)
            VStack(spacing:13) {
                row("Sound Effects","sound",prefs.sound) {
                    game.settings { $0.sound.toggle() }
                }
                if game.feedback.supportsHaptics {
                    row("Vibration","haptic",prefs.vibration) {
                        game.settings { $0.vibration.toggle() }
                        if prefs.vibration { UIImpactFeedbackGenerator(style:.light).impactOccurred() }
                    }
                }
            }
            VStack(spacing:12) {
                row("Help","help") { game.help() }
                row("Privacy Policy","shield") { game.page = .privacy }
                row("Contact Support","mail") {
                    guard let address = Publisher.email, let url = URL(string:"mailto:"+address) else {
                        game.panel = .support
                        return
                    }
                    openURL(url) { ok in if !ok { game.panel = .unavailable } }
                }
            }.padding(.top,23)
            Button { game.panel = .reset } label: {
                Ink("Reset Records",17,Color(0xFFA8B7),"Heavy")
                    .frame(maxWidth:.infinity).frame(height:52)
                    .background(Color.ink,in:RoundedRectangle(cornerRadius:13))
            }.padding(.horizontal,6).padding(.top,16)
        }.padding(.horizontal,17).frame(minHeight:748,alignment:.top)
    }
    func preview(_ t:Theme) -> some View {
        let c = Config(theme:t)
        let on = prefs.theme == t
        return ZStack(alignment:.topTrailing) {
            VStack(spacing:18) {
                HStack(spacing:-9) {
                    Face(card:Card(t == .poker ? 0 : 1),config:c).rotationEffect(.degrees(-10))
                    Face(card:Card(t == .poker ? 2 : 6),config:c).rotationEffect(.degrees(8)).offset(y:6)
                }.frame(width:107,height:81)
                Ink(t.name,15,on ? .ink : .white,"Heavy").padding(.horizontal,5)
            }.frame(maxWidth:.infinity).frame(height:160)
            Check(on:on).padding(12)
        }.slab(on)
    }
    func row(_ title:String,_ icon:String,_ flag:Bool? = nil,action:@escaping ()->Void) -> some View {
        Button(action:action) {
            HStack(spacing:15) {
                Glyph(icon,26,.gold)
                Ink(title,17,.white,"Heavy")
                Spacer(minLength:2)
                if let on = flag {
                    Capsule().fill(on ? Color.gold : Color(0x465587)).frame(width:52,height:30)
                        .overlay(Circle().fill(on ? Color.ink : .white).frame(width:22,height:22).offset(x:on ? 11 : -11))
                } else { Glyph("next",18,.pale) }
            }.padding(.horizontal,18).frame(height:58).slab()
        }.accessibilityValue(flag.map { $0 ? "On" : "Off" } ?? "")
    }
}

struct Privacy:View {
    @EnvironmentObject var game:Game
    @Environment(\.openURL) var openURL
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            Header("Privacy Policy") { game.page = .settings }
            Glyph("shield",83,.gold).frame(maxWidth:.infinity).padding(.vertical,52)
            Ink("Stored on this device",21,.white,"Heavy").padding(.bottom,16)
            Ink("Your game, personal bests and settings stay on this device. You can play offline. No account or advertising is required.\n\nReset Records clears completed game counts and personal bests. It keeps your current game and preferences.\n\nOpening a policy or support link is your choice. Game data is never attached automatically.",16,.white,"DemiBold",lines:nil)
                .lineSpacing(5).fixedSize(horizontal:false,vertical:true)
            Key("Full Privacy Policy",.snow,58,19) {
                guard let url = Publisher.policy else { game.panel = .link; return }
                openURL(url) { ok in if !ok { game.panel = .link } }
            }.padding(.top,92)
        }.padding(.horizontal,17).frame(minHeight:748,alignment:.top)
    }
}
