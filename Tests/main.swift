import Foundation

let data = try Data(contentsOf:URL(fileURLWithPath:"MessagesExtension/Tactics.json"))
let sets = try JSONDecoder().decode([[Tactic]].self,from:data)
func puzzles(_ day:Int) -> [Tactic] { sets[day % sets.count] }
precondition(sets.count == 730 && Set(sets.flatMap{$0.map(\.id)}).count == 2190)
for (day,set) in sets.enumerated() {
    precondition(set.count == 3)
    var round = Round(day:day)
    for puzzle in set {
        round.reviewing = false
        for step in puzzle.steps {
            precondition(step.board.count == 64 && step.answers.allSatisfy(step.legal.contains))
            round.play(step.answers[0],puzzle:puzzle)
        }
        precondition(round.reviewing)
    }
    precondition(round.mask == 7)
}
var test = Round(day:2)
let first = sets[2][0]
test.play("a0a1",puzzle:first)
precondition(test.results.isEmpty)
test.play(first.steps[0].legal.first{ !first.steps[0].answers.contains($0) }!,puzzle:first)
precondition(test.results == [false])
let friday = Record(scores:[11:7,12:1])
let beforeClose = Standing(friday,Record(),today:11,puzzles:puzzles)
let afterClose = Standing(friday,Record(),today:12,puzzles:puzzles)
precondition(beforeClose.points == [3,0] && beforeClose.wonWeeks.isEmpty)
precondition(afterClose.points == [1,0] && afterClose.wonWeeks == ["1"])
precondition(afterClose.daily == [0,0] && afterClose.history.first?.scores == [3,0])
for week in 1...120 {
    let end = Schedule.closingDay(week)
    let date = Schedule.calendar.date(byAdding:.day,value:end,to:Schedule.origin)!
    precondition(Schedule.calendar.component(.weekday,from:date) == 6)
    precondition(Schedule.week(end) == week && Schedule.week(end+1) == week+1)
}
let me = Record(scores:[0:7,1:7,6:7,8:0,15:7])
let other = Record(scores:[0:0,6:2,8:0,15:2])
func standing(_ today:Int) -> Standing { Standing(me,other,today:today,puzzles:puzzles) }
precondition(standing(1).elo == standing(0).elo)
let sunday = standing(6), monday = standing(7)
precondition(monday.elo == [sunday.elo[1],sunday.elo[1]] && monday.titles == [1,0])
precondition(standing(14).titles == [1,0] && standing(14).history.count == 2)
precondition(standing(15).elo == Standing(other,me,today:15,puzzles:puzzles).elo.reversed())
precondition(sunday.points == [9,1] && sunday.daily == [2,0])
precondition(monday.points == [0,0] && monday.history.first?.scores == [9,1])
let solo = Record(scores:[6:3])
let unopposed = Standing(solo,Record(),today:7,puzzles:puzzles)
precondition(unopposed.wonWeeks == ["0"] && unopposed.daily == [0,0])
precondition(Standing(Record(),solo,today:6,puzzles:puzzles).points == [0,2])
precondition(Standing(Record(),Record(),today:7,puzzles:puzzles).history.isEmpty)
let late = Standing(solo,Record(scores:[6:7]),today:7,puzzles:puzzles)
precondition(late.daily == [0,1] && late.titles == [0,1] && late.history.first?.scores == [2,3])
let split = Standing(solo,Record(scores:[4:5]),today:7,puzzles:puzzles)
precondition(split.daily == [0,0] && split.titles == [0,0])
var received = Record()
received.receive(other.url(today:15),today:15)
received.receive(me.url(today:1),today:15)
precondition(received.scores[0] == 0 && received.scores[1] == 7 && received.scores[15] == 2)
var long = Record()
long.receive(Record(scores:[999:7]).url(today:1000),today:1000)
precondition(long.scores[999] == 7)
let iso = ISO8601DateFormatter()
precondition(Schedule.day(iso.date(from:"2026-12-21T05:59:59Z")!) == 6)
precondition(Schedule.day(iso.date(from:"2026-12-21T06:00:00Z")!) == 7)
print("Passed 2,190 tactic lines, input, scoring, ties, weekly reset, skipped days and card merge tests")

for white in [true,false] {
    for i in 0..<64 {
        let name = Position.name(i)
        precondition(Position.square(name[...]) == i)
        precondition(Position.display(Position.display(i,white:white),white:white) == i)
    }
}
var replies = 0
for puzzle in sets.flatMap({$0}) {
    var board = Position(puzzle.steps[0].board)
    for (i,step) in puzzle.steps.enumerated() {
        if i > 0 { board.apply(step.last); replies += 1 }
        precondition(String((0..<64).map { board.piece($0) ?? "." }) == step.board, puzzle.id)
        let move = step.answers[0]
        let id = board.men.first { $0.square == Position.square(move.prefix(2)) }!.id
        board.apply(move)
        precondition(board.men.contains { $0.id == id && $0.square == Position.square(move.suffix(2)) })
    }
}
print("Verified both orientations and \(replies) animated reply positions")

do {
    let suiteID = "weekly-tests-" + UUID().uuidString
    let isolated = UserDefaults(suiteName:suiteID)!
    defer { isolated.removePersistentDomain(forName:suiteID) }
    let book = WeeklyPrizes(chat:"duel",defaults:isolated)
    precondition(book.pull("1") == nil)
    book.grant(["1","1","2"])
    let id = book.pull("1")!
    book.grant(["1"])
    precondition(book.receipts == ["1":id,"2":-1] && book.pull("1") == nil)
    precondition(WeeklyPrizes(chat:"other",defaults:isolated).receipts.isEmpty)
    let odds = (0..<100).map { WeeklyPrizes.card(roll:$0) }
    precondition(odds == Array(0..<100))
    let variants = (0..<100).map { WeeklyPrizes.card(roll:$0, alternate:true) }
    precondition(variants.map(WeeklyPrizes.base) == odds)
    precondition(Set(variants + odds) == Set(0..<115))
    precondition(variants.filter { $0 >= 100 }.count == 15)
}
precondition(standing(6).wonWeeks.isEmpty && standing(14).wonWeeks == ["0"])

do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let book = WeeklyPrizes(chat:"a", defaults:store)
    book.grant(["week"])
    book.mark(-1)
    book.mark(100)
    precondition(book.played.isEmpty)
    let slot = book.pull("week")!
    book.mark(slot)
    book.mark(slot)
    precondition(book.played[String(slot)] == 1 && book.receipts["week"] == slot)
    precondition(WeeklyPrizes(chat:"b", defaults:store).played.isEmpty)
    book.mark(slot, undo:true)
    book.mark(slot, undo:true)
    precondition(book.played[String(slot)] == 0)
}

do {
    var r = Round(day:2)
    for (i,p) in sets[2].enumerated() {
        r.reviewing = false
        if i == 0 { r.play(p.steps[0].legal.first { !p.steps[0].answers.contains($0) }!,puzzle:p) }
        else { for s in p.steps { r.play(s.answers[0],puzzle:p) } }
    }
    let shared = Record(scores:[2:r.mask],attempts:[2:r.moves!]).url(today:2)
    var peer = Record()
    peer.receive(shared,today:2,puzzles:puzzles)
    precondition(peer.attempts?[2] == r.moves && peer.scores[2] == 6)
    var malformed = Record()
    malformed.receive(URL(string:shared.absoluteString+"bad")!,today:2,puzzles:puzzles)
    precondition(malformed.attempts == nil && malformed.scores[2] == 6)
    let legacy = try JSONDecoder().decode(Record.self,from:Data(#"{"scores":{}}"#.utf8))
    precondition(legacy.attempts == nil)
}

do {
    let ids = WeeklyPrizes.pools.flatMap { $0 }
    precondition(ids.count == 150 && Set(ids) == Set(Array(0..<100) + Array(115..<165)))
    for pool in WeeklyPrizes.pools { precondition(Set(pool.map(WeeklyPrizes.tier)) == Set([0,1,2])) }
}
