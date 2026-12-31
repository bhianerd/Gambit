import SwiftUI

struct Board: View {
    @ObservedObject var game: Game
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var position = Position("")
    @State private var last = ""
    @State private var ply = 0
    @State private var busy = false
    @State private var practice = false
    @State private var outcome: Bool?
    @State private var playback: Task<Void,Never>?
    @State private var pulse = 0
    @State private var captured = false
    @State private var wrongPractice = false

    private var round: Round { game.round }
    private var index: Int { min(2,round.results.count - (round.reviewing ? 1 : 0)) }
    private var puzzle: Tactic { Schedule.puzzles(game.today)[index] }
    private var step: Tactic.Step { puzzle.steps[min(ply,puzzle.steps.count-1)] }
    private var reviewing: Bool { round.reviewing && !practice }
    private var side: String { puzzle.white ? "White" : "Black" }

    private func load(_ n: Int) {
        ply = n
        position = Position(step.board)
        last = step.last
        outcome = nil
        wrongPractice = false
    }

    private func showAnswer(_ n:Int) {
        load(n)
        last = step.answers[0]
        position.apply(last)
        outcome = true
    }

    private func slide(_ move:String, dragged:Bool = false) {
        captured = position.piece(Position.square(move.dropFirst(2).prefix(2))) != nil
        withAnimation(reduced || dragged ? nil : .easeInOut(duration:0.17)) {
            position.apply(move)
            last = move
        }
        pulse += 1
    }

    private func play(_ move:String,_ dragged:Bool) {
        guard !busy, !reviewing, step.legal.contains(move) else { return }
        let right = step.answers.contains(move)
        let next = ply + 1
        let reply = next < puzzle.steps.count ? puzzle.steps[next].last : nil
        busy = true
        wrongPractice = false
        slide(move,dragged:dragged)
        // Save before animating the reply so dismissing Messages can't lose a move.
        if !practice { game.play(move) }
        playback = Task { @MainActor in
            do {
                try await Task.sleep(for:.milliseconds(dragged || reduced ? 90 : 195))
                if !right {
                    outcome = false
                    if practice {
                        try await Task.sleep(for:.milliseconds(550))
                        withAnimation(reduced ? nil : .easeOut(duration:0.17)) { load(ply) }
                        wrongPractice = true
                    }
                } else if let reply {
                    try await Task.sleep(for:.milliseconds(reduced ? 70 : 145))
                    slide(reply)
                    try await Task.sleep(for:.milliseconds(reduced ? 50 : 180))
                    ply = next
                } else {
                    practice = false
                    outcome = true
                }
                busy = false
            } catch { return }
        }
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.height < 550
            let width = min(geo.size.width-16, max(160,geo.size.height-227),540)
            if wide {
                HStack(spacing:18) {
                    board.frame(width:max(80,min(geo.size.height-12,geo.size.width*0.52)))
                    ScrollView { controls }
                }.padding(.horizontal,14).frame(maxHeight:.infinity)
            } else {
                VStack(spacing:0) {
                    header.padding(.horizontal,18).frame(height:48)
                    Spacer(minLength:0)
                    prompt.frame(height:60).padding(.horizontal,18)
                    board.frame(width:width).padding(.vertical,10)
                    footer.frame(height:98).padding(.horizontal,16)
                    Spacer(minLength:0)
                }.frame(maxWidth:580).frame(maxWidth:.infinity)
            }
        }
        .onAppear {
            busy = false
            practice = false
            if round.reviewing { showAnswer(0) } else {
                load(round.step)
                game.round.startClock()
                game.save()
            }
        }
        .onDisappear { playback?.cancel() }
        .sensoryFeedback(trigger:pulse) { _,_ in
            .impact(weight:captured ? .medium : .light,intensity:captured ? 0.85 : 0.55)
        }
        .sensoryFeedback(trigger:outcome) { _,new in
            guard let new else { return nil }
            return new ? .success : .warning
        }
    }

    private var controls: some View {
        VStack(spacing:15) { header; prompt; footer }
    }
    private var board: some View {
        Surface(position:position,white:puzzle.white,
                legal:busy || reviewing ? [] : Set(step.legal),last:last,badge:outcome,move:play)
            .id(index)
    }
    private var header: some View {
        HStack {
            Button { game.playing = false } label: {
                Image(systemName:"chevron.left").font(.headline).frame(width:34,height:40)
            }.accessibilityLabel("Standings")
            Spacer()
            HStack(spacing:6) {
                ForEach(0..<3,id:\.self) { i in
                    Capsule().fill(i < round.results.count ? (round.results[i] ? lime : coral) :
                                    (i == index ? .white : .white.opacity(0.18)))
                        .frame(width:28,height:5)
                }
            }
            Spacer()
            Text("\(index+1)/3").font(.subheadline.bold().monospacedDigit()).frame(width:34)
        }.foregroundStyle(.white)
    }
    private var prompt: some View {
        HStack(spacing:10) {
            ChessPiece(kind:puzzle.white ? "K" : "k").frame(width:31,height:31)
                .frame(width:40,height:40).background(.white.opacity(0.13),in:RoundedRectangle(cornerRadius:12))
            VStack(alignment:.leading,spacing:2) {
                Text(reviewing && !busy ? (round.results.last == true ? "Solved" : "Review the line") : "\(side) to move")
                    .font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.7)
                Group {
                    if practice {
                        Text("Practice · Unscored")
                    } else if let start = round.started {
                        Label { Text(start,style:.timer).monospacedDigit() } icon: { Image(systemName:"stopwatch") }
                    } else if let ms = round.times?[index], ms > 0 {
                        Text(String(format:"%.3f s",Double(ms)/1000)).monospacedDigit()
                    } else {
                        Text("Daily tactics")
                    }
                }.foregroundStyle(muted).font(.subheadline)
            }
            Spacer()
            Label(String(puzzle.rating),systemImage:"chart.bar.fill").font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(muted).accessibilityLabel("Puzzle rating \(puzzle.rating)")
        }
    }
    private var footer: some View {
        VStack(spacing:6) {
            if busy {
                Text(" ").frame(height:42)
            } else if reviewing {
                HStack {
                    if outcome == false {
                        Button("Show solution") { showAnswer(0) }
                    } else {
                        Button { showAnswer(ply-1) } label: { Image(systemName:"chevron.left").frame(width:34,height:38) }
                            .disabled(ply == 0).accessibilityLabel("Previous move")
                        Text("\(last.prefix(2)) → \(last.suffix(2))").font(.body.bold().monospaced())
                        Button { showAnswer(ply+1) } label: { Image(systemName:"chevron.right").frame(width:34,height:38) }
                            .disabled(ply+1 == puzzle.steps.count).accessibilityLabel("Next move")
                    }
                    Spacer()
                    Button { practice = true; load(0) } label: { Label("Replay",systemImage:"arrow.counterclockwise") }
                }.font(.subheadline.bold()).frame(height:38)
                Button(game.done ? "See results" : "Next puzzle") {
                    if game.done { game.playing = false }
                    else {
                        game.round.reviewing = false
                        game.round.startClock()
                        game.save()
                        load(0)
                    }
                }.buttonStyle(Action())
            } else {
                Text(wrongPractice ? "Try another move" : ply == 0 ? "Find the best move" : "Find the follow-up")
                    .font(.headline)
                if practice {
                    Button("Show solution") { practice = false; showAnswer(ply) }
                } else {
                    Text("Drag a piece or tap two squares").foregroundStyle(muted).font(.subheadline)
                }
            }
        }
    }
}
