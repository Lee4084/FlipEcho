import Foundation

/// Keeps card targets reachable in narrow windows. Only the grid can scroll.
struct GridLayout {
    let columns:Int
    let rows:Int
    let width:CGFloat
    let height:CGFloat
    let xGap:CGFloat
    let yGap:CGFloat
    let shadow:CGFloat
    let scrolls:Bool

    static func challengeArea(_ size:CGSize,duo:Bool) -> (scale:CGFloat,width:CGFloat,height:CGFloat) {
        let scale = min(1.4,max(1,size.width/480))
        let pad = min(10*scale,max(4,(size.width-366)/2))
        let remaining = size.height - (108 + (duo ? 44 : 70))*scale - 12
        return (scale,size.width-2*pad,max(60,remaining))
    }

    init(config c:Config,width w:CGFloat,height h:CGFloat) {
        if c.isChallenge {
            columns = min(c.columns,max(1,Int((w+2)/46)))
            rows = (c.pairCount*2+columns-1)/columns
            let x = CGFloat(columns), y = CGFloat(rows)
            xGap = min(14,w*0.02,max(2,(w-44*x)/max(1,x-1)))
            yGap = max(4,min(15,h*0.012,(h-44*y-4)/max(1,y-1)))
            let available = max(44,(h-2-yGap*(y-1))/(y+5.0/112))
            width = max(44,min((w-xGap*(x-1))/x,available/1.06))
            height = min(available,width*1.4)
            shadow = max(4,ceil(height*5/112))
            scrolls = y*height + yGap*(y-1) + shadow > h + 0.1
        } else {
            columns = c.level.columns
            rows = c.pairCount*2/columns
            xGap = min(19,w*0.027)
            yGap = min(xGap*1.35,max(5,(h-CGFloat(rows)*45)/CGFloat(rows)))
            let maxH = max(44,(h-yGap*CGFloat(rows-1))/CGFloat(rows))
            let maxW = (w-xGap*CGFloat(columns-1))/CGFloat(columns)
            width = max(44,min(maxW,maxH/(h < 398 || w > 490 ? 1.07 : 1.25)))
            height = min(maxH,width*1.46)
            shadow = 0
            scrolls = false
        }
    }
}
