import SwiftUI

/// Original 48-unit silhouettes. Use the same shapes at board and icon sizes.
struct ChessPiece: View, Equatable {
    let kind: Character
    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 48, y: size.height / 48)
            let white = kind.isUppercase
            let ink = Color(red:0.075,green:0.09,blue:0.115)
            let fill = white ? Color(red:1,green:0.99,blue:0.94) : Color(red:0.16,green:0.18,blue:0.215)
            let accent = white ? ink : Color(red:0.86,green:0.88,blue:0.89)
            func draw(_ path: Path, detail: Bool = false, width: CGFloat = 2) {
                if !detail { ctx.fill(path, with:.color(fill)) }
                ctx.stroke(path, with:.color(detail ? accent : ink),
                    style: StrokeStyle(lineWidth:width,lineCap:.round,lineJoin:.round))
            }
            func line(_ points: [CGFloat], detail: Bool = false, width: CGFloat = 2) {
                var p = Path()
                p.move(to: CGPoint(x:points[0],y:points[1]))
                for i in stride(from:2,to:points.count,by:2) {
                    p.addLine(to:CGPoint(x:points[i],y:points[i+1]))
                }
                if !detail { p.closeSubpath() }
                draw(p,detail:detail,width:width)
            }
            func dot(_ x: CGFloat,_ y: CGFloat,_ r: CGFloat) {
                draw(Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2)),width:1.7)
            }
            var p = Path()
            func start(_ x: CGFloat,_ y: CGFloat) { p.move(to:.init(x:x,y:y)) }
            func to(_ x: CGFloat,_ y: CGFloat) { p.addLine(to:.init(x:x,y:y)) }
            func curve(_ a: CGFloat,_ b: CGFloat,_ c: CGFloat,_ d: CGFloat,_ x: CGFloat,_ y: CGFloat) {
                p.addCurve(to:.init(x:x,y:y),control1:.init(x:a,y:b),control2:.init(x:c,y:d))
            }
            let type = kind.lowercased()
            switch type {
            case "p":
                start(11,39); curve(11,33,19,33,19,24); to(16,24)
                curve(14,24,14,20,17,20); to(20,20)
                curve(12,14,17,6,24,6); curve(31,6,36,14,28,20)
                to(31,20); curve(34,20,34,24,32,24); to(29,24)
                curve(29,33,37,33,37,39); p.closeSubpath(); draw(p)
                line([19,24,29,24],detail:true,width:1.6)
            case "r":
                line([10,38,15,32,16,21,10,16,10,6,16,6,16,11,21,11,21,6,27,6,27,11,32,11,32,6,38,6,38,16,32,21,33,32,38,38])
                line([13,16,35,16],detail:true,width:1.6)
                line([17,21,31,21],detail:true,width:1.6)
                line([16,32,32,32],detail:true,width:1.6)
            case "n":
                start(12,38); curve(12,30,23,30,24,20); to(16,25)
                to(12,29); to(6,25); to(7,21); to(15,11); to(15,5)
                to(21,9); to(27,5); to(26,10)
                curve(39,14,39,29,38,38); p.closeSubpath(); draw(p)
                line([17,16,19,15],detail:true,width:2.6)
                line([10,23,11,22],detail:true,width:1.6)
                var mane = Path()
                mane.move(to:.init(x:27,y:15))
                mane.addQuadCurve(to:.init(x:33,y:32),control:.init(x:34,y:20))
                draw(mane,detail:true,width:1.8)
            case "b":
                dot(24,6,3)
                start(11,38); curve(12,34,19,31,18,27)
                curve(7,22,19,11,24,8); curve(29,11,41,22,30,27)
                curve(29,31,36,34,37,38); p.closeSubpath(); draw(p)
                line([28,13,22,21],detail:true,width:2.6)
                line([18,27,30,27],detail:true)
                line([17,31,31,31],detail:true,width:1.5)
            case "q":
                line([10,38,15,31,7,13,17,23,15,8,22,21,24,5,27,21,33,8,31,23,41,13,33,31,38,38])
                for (x,y) in [(7,13),(15,8),(24,5),(33,8),(41,13)] { dot(CGFloat(x),CGFloat(y),2.6) }
                line([15,27,33,27],detail:true,width:1.7)
                line([16,31,32,31],detail:true,width:1.7)
            default:
                line([22,16,22,10,18,10,18,6,22,6,22,2,26,2,26,6,30,6,30,10,26,10,26,16],width:1.7)
                start(11,38); to(15,31)
                curve(-1,14,16,9,24,19); curve(32,9,49,14,33,31)
                to(37,38); p.closeSubpath(); draw(p)
                line([24,19,24,26],detail:true)
                line([15,27,33,27],detail:true,width:1.7)
                line([16,31,32,31],detail:true,width:1.7)
            }
            let edge: CGFloat = type == "p" ? 10 : 8
            line([edge,42,edge,39,edge+3,36,45-edge,36,48-edge,39,48-edge,42])
            if !white { line([edge+4,37,44-edge,37],detail:true,width:1.4) }
        }
    }
}
