import SwiftUI

extension Color {
    init(_ hex: Int) {
        self.init(red: Double(hex >> 16)/255, green: Double((hex >> 8) & 255)/255, blue: Double(hex & 255)/255)
    }
    static let ink = Color(0x040D40), gold = Color(0xFFEA00), pale = Color(0xBED9FF)
    static let good = Color(0x60FFCC), miss = Color(0xFF8C8C)
}
enum Finish {
    case yellow, snow, red, blue, well
    var fill: LinearGradient {
        let colors: [Int]
        switch self {
        case .yellow: colors = [0xFFFA6A,0xFFEA00,0xFFD308]
        case .snow: colors = [0xFFFFFF,0xF0F5FF,0xCCDDFF]
        case .red: colors = [0xFF4653,0xE21237]
        case .blue: colors = [0x277BFF,0x1045E3,0x0826AE]
        case .well: colors = [0x02114D,0x071E86]
        }
        return LinearGradient(colors: colors.map { Color($0) }, startPoint: .topLeading, endPoint: UnitPoint(x:0.04,y:1))
    }
    var edge: Color {
        switch self {
        case .yellow: return Color(0xCC7D02)
        case .snow: return Color(0x899CCF)
        case .red: return Color(0x890A2A)
        default: return Color(0x05165B)
        }
    }
    var ink: Color { self == .yellow || self == .snow ? .ink : .white }
}

struct Ink: View {
    let value: String
    let size: CGFloat
    let color: Color
    let style: String
    let lines: Int?
    
    init(_ value:String, _ size:CGFloat = 16, _ color:Color = .white, _ style:String = "Bold", lines:Int? = 1) {
        self.value = value
        self.size = size
        self.color = color
        self.style = style
        self.lines = lines
    }
    var body: some View {
        Text(verbatim:value)
            .tracking(style.contains("Italic") ? -0.5 : 0)
            .font(.custom("AvenirNext-" + style, size:size, relativeTo:.body))
            .dynamicTypeSize(...(lines == 1 ? DynamicTypeSize.xxxLarge : .accessibility2))
            .foregroundColor(color)
            .lineLimit(lines).minimumScaleFactor(lines == 1 ? 0.55 : 0.85)
    }
}

struct Shout: View {
    let title:String
    var size:CGFloat = 32
    var color:Color = .white
    init(_ title:String,_ size:CGFloat = 32,_ color:Color = .white) {
        self.title = title
        self.size = size
        self.color = color
    }
    var body: some View {
        Ink(title.uppercased(),size,color,"HeavyItalic")
            .shadow(color:Color(0xFC1531),radius:0,x:0,y:3)
            .shadow(color:.ink,radius:0,x:1.6,y:1.5)
            .shadow(color:.ink,radius:0,x:-1.6,y:0)
            .accessibilityLabel(title)
    }
}

struct Glyph: View {
    let name:String
    let size:CGFloat
    let tint:Color
    init(_ name:String,_ size:CGFloat,_ tint:Color = .white) {
        self.name = name
        self.size = size
        self.tint = tint
    }
    var body: some View {
        Image("ic-"+name).renderingMode(name == "warning" ? .original : .template).resizable()
            .foregroundColor(tint).frame(width:size*48/34,height:size*48/34)
            .frame(width:size,height:size)
            .overlay {
                if name == "shield" && tint != .ink {
                    Image("ic-check").resizable().frame(width:size*0.73,height:size*0.73)
                }
            }.accessibilityHidden(true)
    }
}

struct StageBackground: View {
    var home = false
    var body: some View {
        Image(home ? "Cover" : "Stage").resizable().accessibilityHidden(true)
    }
}
struct Slab: ViewModifier {
    var selected:Bool
    func body(content:Content) -> some View {
        let shape = RoundedRectangle(cornerRadius:15)
        content.background(shape.fill((selected ? Finish.snow : .well).fill)
            .overlay(shape.strokeBorder(selected ? .white : Color(0x385ED3),lineWidth:1.2))
            .background(shape.fill(Color.ink).offset(y:4)))
        .contentShape(Rectangle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
extension View {
    func slab(_ selected:Bool = false) -> some View { modifier(Slab(selected:selected)) }
    func left() -> some View { frame(maxWidth:.infinity,alignment:.leading) }
}
struct Check: View {
    let on:Bool
    var body:some View {
        ZStack {
            if on { Circle().fill(Color.ink); Glyph("check",20,.gold) }
            else { Circle().strokeBorder(Color(0x7EA5FF),lineWidth:2).padding(1) }
        }.frame(width:24,height:24).accessibilityHidden(true)
    }
}

struct Slanted: Shape {
    var slant:CGFloat
    func path(in rect:CGRect) -> Path {
        let box = CGRect(x:0,y:0,width:max(0,rect.width-slant),height:rect.height)
        return Path(roundedRect:box,cornerRadius:12)
            .applying(CGAffineTransform(a:1,b:0,c:-slant/max(1,rect.height),d:1,tx:slant,ty:0))
    }
}
struct ActionKeyStyle: ButtonStyle {
    var finish:Finish
    var slant:CGFloat
    func makeBody(configuration: Configuration) -> some View {
        let base = Slanted(slant:slant)
        let depth:CGFloat = configuration.isPressed ? 3 : 0
        configuration.label
            .background(base.fill(finish.fill).overlay(base.stroke(.white.opacity(0.42),lineWidth:1.4).padding(1)))
            .offset(y:depth)
            .background(base.fill(finish.edge).offset(y:5))
            .background(base.fill(Color(0x01082F)).offset(y:9))
            .contentShape(Rectangle())
    }
}

struct Key: View {
    var title:String
    var finish:Finish = .yellow
    var height:CGFloat = 57
    var size:CGFloat = 21
    var icon:String?
    var action:()->Void
    init(_ title:String,_ finish:Finish = .yellow,_ height:CGFloat = 57,_ size:CGFloat = 21,icon:String? = nil,action:@escaping ()->Void) {
        self.title = title
        self.finish = finish
        self.height = height
        self.size = size
        self.icon = icon
        self.action = action
    }
    var body: some View {
        Button(action:action) {
            ZStack {
                if let icon { Glyph(icon,46,finish.ink).offset(x:4,y:-16) }
                Ink(title,size,finish.ink,"HeavyItalic")
                    .padding(.horizontal,icon == nil ? 14 : 16)
                    .offset(x:icon == nil ? 0 : -6,y:icon == nil ? 0 : 32)
            }.frame(maxWidth:.infinity).frame(height:height)
        }.buttonStyle(ActionKeyStyle(finish:finish,slant:icon == nil ? 9 : 19))
    }
}

struct Header: View {
    let title:String
    let back:()->Void
    init(_ title:String,back:@escaping ()->Void) { self.title = title; self.back = back }
    var body:some View {
        ZStack(alignment:.leading) {
            Shout(title,title.count > 11 ? 27 : 32).padding(.horizontal,49).frame(maxWidth:.infinity)
            Button(action:back) {
                Glyph("back",24).frame(width:50,height:48)
                    .background(Color(0x031358),in:RoundedRectangle(cornerRadius:13))
            }.offset(x:-5).accessibilityLabel("Back")
        }.frame(height:48)
    }
}
