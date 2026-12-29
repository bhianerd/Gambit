import SwiftUI

struct Surface: View {
    let position: Position
    let white: Bool
    let legal: Set<String>
    let last: String
    let badge: Bool?
    let move: (String, Bool) -> Void
    @State private var selected: Int?
    @GestureState private var finger: DragGesture.Value?
    @Environment(\.accessibilityReduceMotion) private var reduced
    private let light = Color(red:0.935,green:0.925,blue:0.83)
    private let dark = Color(red:0.43,green:0.57,blue:0.44)

    private func hit(_ p: CGPoint, _ s: CGFloat) -> Int? {
        guard s > 0, p.x >= 0, p.y >= 0, p.x < 8*s, p.y < 8*s else { return nil }
        return Position.display(Int(p.x/s) + 8*Int(p.y/s),white:white)
    }
    private func center(_ square: Int,_ s: CGFloat) -> CGPoint {
        let i = Position.display(square,white:white)
        return CGPoint(x:(CGFloat(i%8)+0.5)*s,y:(CGFloat(i/8)+0.5)*s)
    }
    private func movable(_ i: Int) -> Bool {
        legal.contains { $0.hasPrefix(Position.name(i)) }
    }
    private func tap(_ i: Int) {
        if let selected {
            let uci = Position.name(selected) + Position.name(i)
            if legal.contains(uci) { self.selected = nil; move(uci,false); return }
        }
        selected = selected != i && movable(i) ? i : nil
    }
    private func gesture(_ s: CGFloat) -> some Gesture {
        DragGesture(minimumDistance:0,coordinateSpace:.local)
            .updating($finger) { value, state, transaction in
                transaction.disablesAnimations = true
                state = value
            }
            .onEnded { value in
                guard let from = hit(value.startLocation,s),let to = hit(value.location,s) else {
                    selected = nil; return
                }
                if from == to { tap(to); return }
                let uci = Position.name(from)+Position.name(to)
                selected = nil
                if legal.contains(uci) { move(uci,true) }
                else if !movable(from) && movable(to) { selected = to }
            }
    }
    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width / 8
            let source = finger.flatMap { hit($0.startLocation,s) }.flatMap { movable($0) ? $0 : nil }
            let held = finger.flatMap { hypot($0.translation.width,$0.translation.height) > 3 ? source : nil }
            let hover = finger.flatMap { hit($0.location,s) }
            let focus = source ?? selected
            let targets = focus.map { i in Set(legal.filter { $0.hasPrefix(Position.name(i)) }.map { Position.square($0.suffix(2)) }) } ?? []
            ZStack(alignment:.topLeading) {
                Canvas { ctx, _ in
                    for i in 0..<64 {
                        let p = center(i,s)
                        let rect = CGRect(x:p.x-s/2,y:p.y-s/2,width:s,height:s)
                        let pale = (i%8+i/8)%2 == 1
                        ctx.fill(Path(rect.insetBy(dx:-0.35,dy:-0.35)),with:.color(pale ? light : dark))
                        let text = Position.name(i)
                        if last.hasPrefix(text) || last.dropFirst(2).prefix(2) == text {
                            ctx.fill(Path(rect),with:.color(Color.yellow.opacity(0.39)))
                        }
                        if focus == i { ctx.fill(Path(rect),with:.color(lime.opacity(0.73))) }
                        if held != nil && hover == i {
                            ctx.stroke(Path(rect.insetBy(dx:1.5,dy:1.5)),with:.color(.white.opacity(0.88)),lineWidth:3)
                        }
                        if targets.contains(i) {
                            let ring = position.piece(i) != nil
                            let r = s * (ring ? 0.47 : 0.145)
                            let circle = Path(ellipseIn:CGRect(x:p.x-r,y:p.y-r,width:r*2,height:r*2))
                            let color = GraphicsContext.Shading.color(Color.black.opacity(0.23))
                            if ring { ctx.stroke(circle,with:color,lineWidth:s*0.095) }
                            else { ctx.fill(circle,with:color) }
                        }
                        let label = { (t:String) in Text(t).font(.system(size:s*0.21,weight:.bold)).foregroundColor(pale ? dark : light) }
                        let slot = Position.display(i,white:white)
                        if slot%8 == 0 { ctx.draw(label(String(text.suffix(1))),at:.init(x:2,y:rect.minY+1),anchor:.topLeading) }
                        if slot/8 == 7 { ctx.draw(label(String(text.prefix(1))),at:.init(x:rect.maxX-2,y:rect.maxY-1),anchor:.bottomTrailing) }
                    }
                }.clipShape(RoundedRectangle(cornerRadius:8))
                ForEach(position.men) { man in
                    let lifted = held == man.square
                    let point = center(man.square,s)
                    ChessPiece(kind:man.kind).equatable()
                        .frame(width:s,height:s)
                        .scaleEffect(lifted && !reduced ? 1.32 : 1)
                        .shadow(color:.black.opacity(lifted ? 0.3 : 0.14),radius:lifted ? 5 : 0.6,y:lifted ? 6 : 1)
                        .position(lifted ? CGPoint(x:finger!.location.x,y:finger!.location.y-s*0.52) : point)
                        .zIndex(lifted ? 3 : last.dropFirst(2).prefix(2) == Position.name(man.square) ? 1 : 0)
                        .transition(.opacity)
                }
                if let badge, last.count >= 4 {
                    let p = center(Position.square(last.dropFirst(2).prefix(2)),s)
                    Image(systemName:badge ? "checkmark" : "xmark").font(.system(size:s*0.22,weight:.black))
                        .foregroundStyle(.white).frame(width:s*0.48,height:s*0.48)
                        .background(badge ? Color(red:0.18,green:0.62,blue:0.31) : coral,in:Circle())
                        .overlay(Circle().stroke(.white,lineWidth:1.5))
                        .position(x:min(7.8*s,p.x+s*0.36),y:max(0.2*s,p.y-s*0.36)).zIndex(2)
                }
            }.contentShape(Rectangle()).gesture(gesture(s))
            .onChange(of:legal) { selected = nil }
            .sensoryFeedback(.selection,trigger:selected) { _,new in new != nil }
            .accessibilityRepresentation {
                Grid(horizontalSpacing:0,verticalSpacing:0) {
                    ForEach(0..<8,id:\.self) { row in
                        GridRow {
                            ForEach(0..<8,id:\.self) { col in
                                let i = Position.display(row*8+col,white:white)
                                Button(accessibilityName(i,targets)) { tap(i) }
                            }
                        }
                    }
                }
            }
        }.aspectRatio(1,contentMode:.fit)
    }
    func accessibilityName(_ i:Int,_ targets:Set<Int>) -> String {
        var result = Position.name(i)
        if let piece = position.piece(i) {
            let names = ["p":"pawn","n":"knight","b":"bishop","q":"queen","r":"rook","k":"king"]
            result += (piece.isUppercase ? " white " : " black ") + (names[piece.lowercased()] ?? "")
        }
        if selected == i { result += " selected" }
        if targets.contains(i) { result += " legal destination" }
        return result
    }
}
