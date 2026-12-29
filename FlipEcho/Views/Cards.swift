import SwiftUI

enum Rim { case none, pick, hit, miss }
struct Face: View {
    let card:Card
    let config:Config
    var rim:Rim = .none
    var body:some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let k = w/80
            let color:Color = rim == .hit ? .good : (rim == .miss ? .miss : .gold)
            Image(card.asset(config,compact:h/w < 1.28)).resizable()
                .frame(width:w,height:h*117/112).position(x:w/2,y:h*117/224)
            if rim != .none {
                RoundedRectangle(cornerRadius:11*k).stroke(color,lineWidth:3*k).padding(0.7*k)
            }
            if config.isChallenge {
                // Keep the bottom row of seven- and eight-symbol faces unobstructed.
                let rule = card.rule(config)
                let dense = rule == .quantities && card.side == 1 && card.faceIndex >= 4
                let size = dense ? min(18,max(10,h*0.18)) : min(23,max(12,19*k))
                RuleMark(mode:rule,size:size)
                    .position(x:dense ? w/2 : size*0.62+1,y:dense ? h-size*0.5+3 : h-size/2-1)
            }
            if rim == .hit || rim == .miss {
                Circle().fill(color).overlay(Circle().strokeBorder(Color.ink,lineWidth:1.8*k))
                    .overlay(Glyph(rim == .hit ? "check" : "cross",14*k,.ink))
                    .frame(width:20.8*k,height:20.8*k).position(x:w-10*k,y:10*k)
            }
        }.accessibilityHidden(true)
    }
}

struct Twin:View {
    let mode:Mode
    let theme:Theme
    let width:CGFloat
    var body:some View {
        let id = [0,1,2][mode.rawValue]
        let c = Config(mode:mode,theme:theme)
        HStack(spacing:-width*0.13) {
            Face(card:Card(id),config:c).rotationEffect(.degrees(-7))
            Face(card:Card(id,mode == .classic ? 0 : 1),config:c).rotationEffect(.degrees(7))
        }.frame(width:width*1.87,height:width*1.4)
    }
}

// The visible side changes only at the center of the turn.
struct FlipSurface:AnimatableModifier {
    var angle:Double
    var animatableData:Double {
        get { angle }
        set { angle = newValue }
    }
    func body(content:Content) -> some View {
        ZStack {
            if angle >= 90 {
                content.rotation3DEffect(.degrees(angle-180),axis:(0,1,0),perspective:0.35)
            } else {
                GeometryReader { g in
                    Image("Back").resizable().frame(width:g.size.width,height:g.size.height*117/112)
                }.rotation3DEffect(.degrees(angle),axis:(0,1,0),perspective:0.35)
            }
        }
    }
}

struct CardStyle:ButtonStyle {
    func makeBody(configuration:Configuration) -> some View { configuration.label }
}

struct CardGrid:View {
    @EnvironmentObject var game:Game
    @Environment(\.accessibilityReduceMotion) var reduce
    let round:Round
    var body:some View {
        GeometryReader { geo in
            let grid = GridLayout(config:round.config,width:geo.size.width,height:geo.size.height)
            let cards = LazyVGrid(columns:Array(repeating:GridItem(.fixed(grid.width),spacing:grid.xGap),count:grid.columns),spacing:grid.yGap) {
                ForEach(round.cards) { card in
                    cell(card,grid)
                }
            }.frame(width:geo.size.width)
                .padding(.bottom,grid.shadow)
                .onAppear { game.boardColumns = grid.columns }
                .onChange(of:grid.columns) { game.boardColumns = $0 }
            if grid.scrolls {
                ScrollView(.vertical,showsIndicators:true) { cards }.id(round.id)
            } else {
                cards.frame(height:geo.size.height)
            }
        }
    }
    func cell(_ card:Card,_ grid:GridLayout) -> some View {
        let i = card.slot
        let up = round.isUp(i)
        return Button { game.tap(i,columns:grid.columns) } label: {
            Face(card:card,config:round.config,rim:rim(card))
                .modifier(FlipSurface(angle:up ? 180 : 0))
                .animation(reduce ? nil : .linear(duration:0.11),value:up)
                .frame(width:grid.width,height:grid.height).contentShape(Rectangle())
        }.buttonStyle(CardStyle())
            .accessibilityElement(children:.ignore)
            .accessibilityLabel(round.label(i,columns:grid.columns))
            .accessibilityIdentifier("slot-\(i)")
            .allowsHitTesting(round.phase == .live && !up)
            .accessibilityRemoveTraits(up ? .isButton : [])
    }
    func rim(_ card:Card) -> Rim {
        if round.matched.contains(card.target) { return .hit }
        guard round.selected.contains(card.slot) else { return .none }
        return round.phase == .miss ? .miss : .pick
    }
}
