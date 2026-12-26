import SwiftUI
import Messages

let pine = Color(red:0.15,green:0.12,blue:0.22)
let lime = Color(red:0.40,green:0.85,blue:0.73)
let coral = Color(red:0.97,green:0.46,blue:0.39)
let muted = Color(red:0.68,green:0.71,blue:0.72)

struct Action: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline.bold()).frame(maxWidth:.infinity).frame(height:50)
            .background(coral,in:RoundedRectangle(cornerRadius:15)).foregroundStyle(pine)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.easeOut(duration:0.12),value:configuration.isPressed)
    }
}

struct Home: View {
    @ObservedObject var game: Game
    @State private var review = false
    var body: some View {
        ZStack {
            pine.ignoresSafeArea()
            if game.key.isEmpty {
                Text("Open Gambit in a conversation with one friend.").padding()
            } else if review && game.done && game.expanded {
                DayReview(game:game) { review = false }.id(game.key + String(game.today))
            } else if game.playing && game.expanded {
                Board(game:game).id(game.today)
            } else {
                ScrollView {
                    VStack(spacing:game.expanded ? 20 : 10) {
                        HStack(spacing:6) {
                            ChessPiece(kind:"N").frame(width:31,height:31)
                            Text("Gambit").font(.system(size:25,weight:.bold,design:.rounded))
                            Spacer()
                            Button { game.host?.requestPresentationStyle(.expanded) } label: {
                                Label(game.expanded ? "Weekly duel" : "Standings",systemImage:"trophy.fill")
                                    .font(.subheadline.bold())
                            }.disabled(game.expanded)
                        }
                        lobby
                    }.frame(maxWidth:490).padding(.horizontal,18).padding(.vertical,12).frame(maxWidth:.infinity)
                }
            }
        }.foregroundStyle(.white).tint(lime)
        .onChange(of:game.today) { review = false }
        .onChange(of:game.key) { review = false }
        .task(id:game.today) {
            let next = Schedule.calendar.date(byAdding:.day,value:game.today+1,to:Schedule.origin)!
            do { try await Task.sleep(for:.seconds(max(1,next.timeIntervalSinceNow))); game.refresh() } catch {}
        }
    }

    @ViewBuilder var lobby: some View {
        let s = game.standings
        let theirs = game.match.friend.scores[game.today]
        HStack {
            score("You",s.points[0],game.done ? game.round.mask : nil)
            VStack { Image(systemName:"trophy.fill").foregroundStyle(.yellow).font(.title); Text("Ends Fri").font(.caption2.bold()).foregroundStyle(muted)
                .padding(10).background(pine,in:Capsule()) }
            score("Friend",s.points[1] - (game.done ? 0 : (theirs?.nonzeroBitCount ?? 0)),game.done ? theirs : nil)
        }.padding(.vertical,game.expanded ? 22 : 12)
            .background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:20))
        if !game.note.isEmpty { Text(game.note).font(.callout).foregroundStyle(lime) }
        if game.done {
            Button(action:game.share) { Label("Share result",systemImage:"paperplane.fill") }.buttonStyle(Action())
            Text(theirs == nil ? "Open your friend's card to compare." : "That’s today’s three. See you tomorrow.")
                .foregroundStyle(muted).font(.subheadline)
            Button {
                game.playing = false
                review = true
                game.host?.requestPresentationStyle(.expanded)
            } label: { Label("Review all three", systemImage:"arrow.counterclockwise.circle.fill").font(.headline) }
            Text("Sharing includes your moves. Open your friend’s result to compare.").font(.caption).foregroundStyle(muted)
        } else {
            Button(action:game.start) {
                HStack {
                    Text(game.round.results.isEmpty && game.round.step == 0 ? "Play today’s three" : "Resume tactics")
                    Image(systemName:"arrow.right")
                }
            }.buttonStyle(Action())
            if theirs != nil { Label("Friend’s result hidden until you finish",systemImage:"lock.fill").font(.caption).foregroundStyle(muted) }
            Button("Invite a friend",action:game.share).font(.subheadline.bold()).frame(minHeight:30)
        }
        if game.expanded {
            WinnerShelf(chat:game.key) { id in
                composePrize(id, in:game.host?.activeConversation)
            }.id([game.key] + s.wonWeeks)
            VStack(spacing:16) {
                HStack { Text("Leaderboard").font(.headline); Spacer(); Text("You   /   Friend").font(.caption).foregroundStyle(muted) }
                row("Weekly titles",s.titles)
                row("Head-to-head wins",s.daily)
                row("Duel Elo",s.elo)
                if !s.history.isEmpty { Text("Week ending · points").font(.caption).foregroundStyle(muted) }
                ForEach(s.history.reversed(),id:\.week) { entry in
                    let date = Schedule.calendar.date(byAdding:.day,value:Schedule.closingDay(entry.week),to:Schedule.origin)!
                    row(date.formatted(.dateTime.month().day().year()),entry.scores)
                }
            }.padding(18).background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:18))
            DisclosureGroup("How scoring works") {
                Text("Send and open each other’s results. Finish all three to bank one point per solve, even solo. Most points wins the weekly title. Play through Friday, 11:59 PM Central. Points reset Saturday. Only shared days affect duel Elo and head-to-head wins. More solves wins the day. Ties award no win or title.")
                    .font(.subheadline).foregroundStyle(muted).padding(.top,8)
            }
            Text("Tactics from Lichess · CC0").font(.caption).foregroundStyle(muted)
        }
    }
    func score(_ name:String,_ points:Int,_ mask:Int?) -> some View {
        VStack(spacing:4) {
            Text(name).font(.subheadline.bold()).foregroundStyle(name=="You" ? lime : muted)
            Text(String(points)).font(.system(size:game.expanded ? 36 : 26,weight:.bold,design:.rounded))
                .contentTransition(.numericText())
            Text("pts this week").font(.caption).foregroundStyle(muted)
            if game.done {
                if let mask { marks(mask) }
                else { Text("Pending").font(.caption).foregroundStyle(muted) }
            }
        }.frame(maxWidth:.infinity)
    }
    func row(_ name:String,_ values:[Int]) -> some View {
        HStack { Text(name); Spacer(); Text("\(values[0])   /   \(values[1])").monospacedDigit() }
    }
    func marks(_ mask:Int) -> some View {
        HStack { ForEach(0..<3,id:\.self) { i in
            Image(systemName:mask & (1<<i) != 0 ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(mask & (1<<i) != 0 ? lime : coral)
        } }
    }
}

private struct DayReview: View {
    @ObservedObject var game: Game
    let close: () -> Void
    @State private var index = 0
    @State private var mode = 0
    @State private var step = 0
    @State private var trial: String?
    private var puzzle: Tactic { Schedule.puzzles(game.today)[index] }
    private var line: [String] {
        let solution = puzzle.steps.map { $0.answers[0] }
        switch mode {
        case 0: return game.round.moves?[index] ?? []
        case 1: return game.match.friend.attempts?[game.today]?[index] ?? []
        default: return solution
        }
    }
    private func reset() { step = 0; trial = nil }
    var body: some View {
        ScrollView {
            VStack(spacing:14) {
                HStack {
                    Button(action:close) { Label("Results",systemImage:"chevron.left") }
                    Spacer()
                    Text("Today’s puzzles").font(.headline)
                }
                Picker("Puzzle",selection:$index) {
                    ForEach(0..<3,id:\.self) { i in
                        Text("Puzzle \(i+1)").tag(i)
                    }
                }.pickerStyle(.segmented).onChange(of:index) { reset() }
                Picker("Replay",selection:$mode) {
                    Text("You").tag(0)
                    Text("Friend").tag(1)
                    Text("Solution").tag(2)
                    Text("Retry").tag(3)
                }.pickerStyle(.segmented).onChange(of:mode) { reset() }
                if line.isEmpty {
                    Text(mode == 1 && game.match.friend.scores[game.today] == nil ?
                         "Open your friend’s shared result to compare." : "No moves recorded for this result. You can still review the solution.")
                        .padding()
                } else { replay }
            }.frame(maxWidth:520).padding().frame(maxWidth:.infinity)
        }
    }
    private var replay: some View {
        let i = min(step,line.count-1)
        let position = puzzle.steps[i]
        let move = mode == 3 ? trial : line[i]
        let correct = move.map { position.answers.contains($0) }
        var board = Position(position.board)
        if let move { board.apply(move) }
        return VStack(spacing:12) {
            Text(move.map { "\($0.prefix(2)) → \($0.dropFirst(2))" } ?? (puzzle.white ? "White to move" : "Black to move")).font(.headline)
            Surface(position:board, white:puzzle.white, legal:mode == 3 && trial == nil ? Set(position.legal) : [],
                    last:move ?? position.last,badge:correct) { choice,_ in trial = choice }
                .id("\(mode)-\(index)-\(i)")
            if correct == false {
                Text("Missed move · Try \(position.answers[0])").foregroundStyle(coral)
            } else if mode == 3 {
                Text(correct == true && i+1 == line.count ? "Solved · Unscored" : "Practice · Unscored")
            }
            HStack {
                Button("Previous") { step = max(0,i-1); trial = nil }.disabled(i == 0)
                Spacer()
                Text("\(i+1) / \(line.count)")
                Spacer()
                if mode == 3 && (correct == false || i+1 == line.count) {
                    Button("Retry") { reset() }
                } else {
                    Button("Next") { step = i+1; trial = nil }.disabled(i+1 >= line.count || correct != true)
                }
            }.buttonStyle(.bordered)
        }
    }
}
