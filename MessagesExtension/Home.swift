import SwiftUI
import Messages

let pine = Color(red:0.085,green:0.099,blue:0.108)
let lime = Color(red:0.69,green:0.86,blue:0.47)
let coral = Color(red:0.97,green:0.46,blue:0.39)
let muted = Color(red:0.68,green:0.71,blue:0.72)

struct Action: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline.bold()).frame(maxWidth:.infinity).frame(height:50)
            .background(lime,in:RoundedRectangle(cornerRadius:15)).foregroundStyle(pine)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.easeOut(duration:0.12),value:configuration.isPressed)
    }
}

struct Home: View {
    @ObservedObject var game: Game
    var body: some View {
        ZStack {
            pine.ignoresSafeArea()
            if game.key.isEmpty {
                Text("Open Gambit in a conversation with one friend.").padding()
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
            Text("Ends Fri").font(.caption2.bold()).foregroundStyle(muted)
                .padding(10).background(pine,in:Capsule())
            score("Friend",s.points[1] - (game.done ? 0 : (theirs?.nonzeroBitCount ?? 0)),game.done ? theirs : nil)
        }.padding(.vertical,game.expanded ? 22 : 12)
            .background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:20))
        if !game.note.isEmpty { Text(game.note).font(.callout).foregroundStyle(lime) }
        if game.done {
            Button(action:game.share) { Label("Share result",systemImage:"paperplane.fill") }.buttonStyle(Action())
            Text(theirs == nil ? "Open your friend's card to compare." : "That’s today’s three. See you tomorrow.")
                .foregroundStyle(muted).font(.subheadline)
            if game.round.reviewing { Button("Review last puzzle",action:game.start) }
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
