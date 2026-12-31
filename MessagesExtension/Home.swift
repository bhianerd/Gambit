import SwiftUI
import Messages

let pine = Color(red:0.15,green:0.12,blue:0.22)
let lime = Color(red:0.40,green:0.85,blue:0.73)
let coral = Color(red:0.97,green:0.46,blue:0.39)
let muted = Color(red:0.68,green:0.71,blue:0.72)
let cream = Color(red:1,green:0.96,blue:0.85)

// Panels echo the collectible cards: a mint trim around the panel and a dark title bar.
struct CardPanel: ViewModifier {
    var title: String?
    func body(content: Content) -> some View {
        VStack(spacing:14) {
            if let title {
                Text(title).font(.system(.headline,design:.rounded).bold()).foregroundStyle(cream)
                    .frame(maxWidth:.infinity).frame(height:36)
                    .background(Color.black.opacity(0.28),in:RoundedRectangle(cornerRadius:10))
            }
            content
        }
        .padding(title == nil ? 0 : 12)
        .background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:20))
        .overlay(RoundedRectangle(cornerRadius:20).strokeBorder(lime.opacity(0.35),lineWidth:1.5))
    }
}
extension View {
    func cardPanel(_ title: String? = nil) -> some View { modifier(CardPanel(title:title)) }
}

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
    @State private var review: Int?
    var body: some View {
        ZStack {
            pine.ignoresSafeArea()
            if game.key.isEmpty {
                Text("Open Gambit in a conversation with one friend.").padding()
            } else if let day = review, game.expanded, Review.days(mine:game.match.mine,today:game.today).contains(day) {
                DayReview(game:game,close:{ review = nil },day:day).id(game.key + String(day))
            } else if game.playing && game.expanded {
                Board(game:game).id(game.today)
            } else {
                ScrollView {
                    VStack(spacing:game.expanded ? 20 : 10) {
                        HStack(spacing:6) {
                            ChessPiece(kind:"N").frame(width:31,height:31)
                            Text("Gambit").font(.system(size:25,weight:.bold,design:.rounded))
                            Spacer()
                            if !game.expanded {
                                Button { game.host?.requestPresentationStyle(.expanded) } label: {
                                    Label("Standings",systemImage:"trophy.fill").font(.subheadline.bold())
                                }
                            }
                        }
                        lobby
                    }.frame(maxWidth:490).padding(.horizontal,18).padding(.vertical,12).frame(maxWidth:.infinity)
                }
            }
        }.foregroundStyle(.white).tint(lime)
        .onChange(of:game.today) { review = nil }
        .onChange(of:game.key) { review = nil }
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
        }.padding(.vertical,game.expanded ? 22 : 12).cardPanel()
        if !game.note.isEmpty { Text(game.note).font(.callout).foregroundStyle(lime) }
        if game.done {
            if let a = game.match.mine.times?[game.today], let b = game.match.friend.times?[game.today],
               let other = theirs {
                ForEach(0..<3,id:\.self) { i in
                    if (game.round.mask & other & (1 << i)) != 0 && a[i] > 0 && b[i] > 0 {
                        let winner = a[i] == b[i] ? "Both +1" : (a[i] < b[i] ? "You +1" : "Friend +1")
                        Text(String(format:"#%d  %.3fs vs %.3fs · %@",i+1,Double(a[i])/1000,Double(b[i])/1000,winner))
                            .font(.caption.monospacedDigit()).foregroundStyle(lime)
                    }
                }
            }
            Button(action:game.share) { Label("Share result",systemImage:"paperplane.fill") }.buttonStyle(Action())
            Text(theirs == nil ? "Send your result, then open your friend’s card when it arrives." : "That’s today’s three. See you tomorrow.")
                .foregroundStyle(muted).font(.subheadline).multilineTextAlignment(.center)
            Button { openReview(game.today) } label: {
                Label("Review all three", systemImage:"arrow.counterclockwise.circle.fill").font(.headline)
            }
        } else {
            Button(action:game.start) {
                HStack {
                    Text(game.round.results.isEmpty && game.round.step == 0 ? "Play today’s three" : "Resume tactics")
                    Image(systemName:"arrow.right")
                }
            }.buttonStyle(Action())
            if theirs != nil { Label("Friend’s result hidden until you finish",systemImage:"lock.fill").font(.caption).foregroundStyle(muted) }
            Button("Invite a friend",action:game.share).font(.subheadline.bold()).frame(minHeight:30)
            if let past = Review.days(mine:game.match.mine,today:game.today).first {
                Button { openReview(past) } label: {
                    Label("Past puzzles",systemImage:"clock.arrow.circlepath").font(.subheadline.bold())
                }
            }
        }
        if game.expanded {
            WinnerShelf(chat:game.key) { id in
                composePrize(id, in:game.host?.activeConversation)
            }.id([game.key] + s.wonWeeks)
            VStack(spacing:16) {
                HStack { Spacer(); Text("You   /   Friend").font(.caption).foregroundStyle(muted) }
                row("Weekly titles",s.titles)
                row("Head-to-head wins",s.daily)
                row("Duel Elo",s.elo)
                if !s.history.isEmpty { Text("Week ending · points").font(.caption).foregroundStyle(muted) }
                ForEach(s.history.reversed(),id:\.week) { entry in
                    let date = Schedule.calendar.date(byAdding:.day,value:Schedule.closingDay(entry.week),to:Schedule.origin)!
                    row(date.formatted(.dateTime.month().day().year()),entry.scores)
                }
            }.padding(.horizontal,6).padding(.bottom,6).cardPanel("Leaderboard")
            DisclosureGroup("How scoring works") {
                Text("Send and open each other’s results. Finish all three to bank one weekly point per solve, even solo. When both solve a puzzle, only the faster player keeps that point. Equal or missing times give both a point. The clock runs from opening each puzzle until your final move, even if you leave. Speed never affects Elo or daily wins. Most points wins the weekly title. Play through Friday, 11:59 PM Central. Points reset Saturday. Only shared days affect duel Elo and head-to-head wins. More solves wins the day. Ties award no win or title.")
                    .font(.subheadline).foregroundStyle(muted).padding(.top,8)
            }
            Text("Tactics from Lichess · CC0").font(.caption).foregroundStyle(muted)
        }
    }
    func openReview(_ day: Int) {
        game.playing = false
        review = day
        game.host?.requestPresentationStyle(.expanded)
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

struct DayReview: View {
    @ObservedObject var game: Game
    let close: () -> Void
    @State private var day: Int
    @State private var index: Int
    @State private var mode: Int
    init(game: Game, close: @escaping () -> Void, day: Int, index: Int = 0, mode: Int = 0) {
        self.game = game
        self.close = close
        _day = State(initialValue:day)
        _index = State(initialValue:index)
        _mode = State(initialValue:mode)
    }
    @State private var step = 0
    @State private var trial: String?
    private var days: [Int] { Review.days(mine:game.match.mine,today:game.today) }
    private var puzzle: Tactic { Schedule.puzzles(day)[index] }
    private var line: [String] {
        switch mode {
        case 0: return Review.mine(game.match.mine,day:day,index:index)
        case 1: return Review.friend(game.match.friend,mine:game.match.mine,day:day,index:index)
        default: return Review.solution(puzzle,mine:game.match.mine,day:day)
        }
    }
    private func reset() { step = 0; trial = nil }
    private var title: String {
        if day == game.today { return "Today’s puzzles" }
        let date = Schedule.calendar.date(byAdding:.day,value:day,to:Schedule.origin)!
        return date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }
    private func move(_ offset: Int) {
        guard let i = days.firstIndex(of:day), days.indices.contains(i+offset) else { return }
        day = days[i+offset]
        index = 0
        reset()
    }
    var body: some View {
        ScrollView {
            VStack(spacing:14) {
                HStack {
                    Button(action:close) { Label("Results",systemImage:"chevron.left") }
                    Spacer()
                }
                HStack(spacing:12) {
                    Button { move(1) } label: { Image(systemName:"chevron.left.circle.fill").font(.title2) }
                        .disabled(days.last == day).opacity(days.last == day ? 0.3 : 1).accessibilityLabel("Earlier day")
                    VStack(spacing:4) {
                        Text(title).font(.headline)
                        HStack(spacing:14) {
                            dayMarks("You",game.match.mine.scores[day])
                            dayMarks("Friend",game.match.friend.scores[day])
                        }
                    }.frame(maxWidth:.infinity)
                    Button { move(-1) } label: { Image(systemName:"chevron.right.circle.fill").font(.title2) }
                        .disabled(days.first == day).opacity(days.first == day ? 0.3 : 1).accessibilityLabel("Later day")
                }.padding(12).cardPanel()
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
                if mode == 3 || !line.isEmpty { replay } else {
                    Text(emptyNote).foregroundStyle(muted).multilineTextAlignment(.center).padding()
                }
            }.frame(maxWidth:520).padding().frame(maxWidth:.infinity)
        }
        .onChange(of:game.today) { if !days.contains(day) { close() } }
    }
    private var emptyNote: String {
        if mode == 1 {
            return game.match.friend.scores[day] == nil ? "Open your friend’s shared result to compare." :
                "Your friend’s card had their score for this day but not their moves."
        }
        return "No moves recorded for this result. You can still review the solution."
    }
    private func dayMarks(_ name: String,_ mask: Int?) -> some View {
        HStack(spacing:3) {
            Text(name).font(.caption.bold()).foregroundStyle(name == "You" ? lime : muted)
            if let mask {
                ForEach(0..<3,id:\.self) { i in
                    Image(systemName:mask & (1<<i) != 0 ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.caption).foregroundStyle(mask & (1<<i) != 0 ? lime : coral)
                }
            } else { Text("—").font(.caption).foregroundStyle(muted) }
        }
    }
    private var replay: some View {
        let count = mode == 3 ? puzzle.steps.count : line.count
        let i = min(step,count-1)
        let position = puzzle.steps[i]
        let move = mode == 3 ? trial : line[i]
        let correct = move.map { position.answers.contains($0) }
        var board = Position(position.board)
        if let move { board.apply(move) }
        return VStack(spacing:12) {
            Text(move.map { "\($0.prefix(2)) → \($0.dropFirst(2))" } ?? (puzzle.white ? "White to move" : "Black to move")).font(.headline)
            Surface(position:board, white:puzzle.white, legal:mode == 3 && trial == nil ? Set(position.legal) : [],
                    last:move ?? position.last,badge:correct) { choice,_ in trial = choice }
                .id("\(day)-\(mode)-\(index)-\(i)")
            if correct == false {
                Text(mode == 3 ? "Not this one · Try again" : "Missed move · Best was \(position.answers[0].prefix(2)) → \(position.answers[0].dropFirst(2))").foregroundStyle(coral)
            } else if mode == 3 {
                Text(correct == true && i+1 == count ? "Solved · Unscored" : "Practice · Unscored").foregroundStyle(muted)
            }
            HStack {
                Button("Previous") { step = max(0,i-1); trial = nil }.disabled(i == 0)
                Spacer()
                Text("\(i+1) / \(count)").monospacedDigit()
                Spacer()
                if mode == 3 && (correct == false || i+1 == count) {
                    Button("Retry") { reset() }
                } else {
                    Button("Next") { step = i+1; trial = nil }.disabled(i+1 >= count || correct != true)
                }
            }.buttonStyle(.bordered)
        }
    }
}
