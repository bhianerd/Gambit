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

// Review never shows today's puzzles or a friend's moves before the player finishes that day.
do {
    var r = Round(day:20)
    for p in sets[20] { r.reviewing = false; for s in p.steps { r.play(s.answers[0],puzzle:p) } }
    let friend = Record(scores:[18:3,19:7,20:7],attempts:[19:sets[19].map { [$0.steps[0].answers[0]] },20:r.moves!])
    var mine = Record(scores:[18:1,19:5],attempts:[19:sets[19].map { [$0.steps[0].answers[0]] }])
    precondition(Review.days(mine:mine,today:20,bank:730) == [19,18])
    precondition(Review.friend(friend,mine:mine,day:20,index:0).isEmpty)
    precondition(Review.solution(sets[20][0],mine:mine,day:20).isEmpty)
    precondition(Review.mine(mine,day:20,index:0).isEmpty)
    precondition(!Review.friend(friend,mine:mine,day:19,index:1).isEmpty)
    precondition(Review.friend(friend,mine:mine,day:18,index:0).isEmpty) // score only, no moves
    precondition(Review.friend(friend,mine:Record(scores:[19:5]),day:17,index:0).isEmpty)
    mine.scores[20] = 7
    mine.attempts?[20] = r.moves
    precondition(Review.days(mine:mine,today:20,bank:730) == [20,19,18])
    precondition(Review.friend(friend,mine:mine,day:20,index:2) == r.moves![2])
    precondition(Review.solution(sets[20][1],mine:mine,day:20) == sets[20][1].steps.map { $0.answers[0] })
    // A day from one bank cycle ago shares today's puzzles and stays closed until today is done.
    precondition(Review.days(mine:Record(scores:[0:7]),today:730,bank:730).isEmpty)
    precondition(Review.days(mine:Record(scores:[0:7,730:3]),today:730,bank:730) == [730,0])
    precondition(Review.days(mine:Record(scores:[25:7]),today:20,bank:730).isEmpty)
}

// Cards out of order, repeated or tampered never overwrite a known result.
do {
    let a = Record(scores:[3:7,4:1,5:2],attempts:nil)
    var b = Record()
    b.receive(a.url(today:5),today:5)
    b.receive(Record(scores:[3:0]).url(today:3),today:5)
    precondition(b.scores == [3:7,4:1,5:2])
    b.receive(a.url(today:5),today:5)
    precondition(b.scores == [3:7,4:1,5:2])
    var future = Record()
    future.receive(Record(scores:[9:7]).url(today:9),today:5)
    precondition(future.scores.isEmpty)
    var forged = Record()
    forged.receive(URL(string:"https://gambit.invalid/v1/2/CQkJ")!,today:5)
    precondition(forged.scores.isEmpty)
    var host = Record()
    host.receive(URL(string:"https://example.com/v1/0/CA==")!,today:5)
    precondition(host.scores.isEmpty)
    // Results that arrive after Friday rewrite that week's standings when the card is opened.
    let before = Standing(Record(scores:[9:7]),Record(),today:12,puzzles:puzzles)
    let after = Standing(Record(scores:[9:7]),Record(scores:[10:7,11:7]),today:12,puzzles:puzzles)
    precondition(before.wonWeeks == ["1"] && after.wonWeeks.isEmpty && after.titles == [0,1])
}

// Friday cutoff: 11:59 PM Central Friday counts for the week; Saturday starts a new one.
do {
    let iso = ISO8601DateFormatter()
    let friday = Schedule.day(iso.date(from:"2026-12-26T05:59:59Z")!)
    let saturday = Schedule.day(iso.date(from:"2026-12-26T06:00:00Z")!)
    precondition(Schedule.week(friday) == 1 && Schedule.week(saturday) == 2 && Schedule.closingDay(1) == friday)
    let summer = Schedule.day(iso.date(from:"2027-07-03T04:59:59Z")!) // Friday in daylight time
    precondition(Schedule.closingDay(Schedule.week(summer)) == summer)
    let late = Standing(Record(scores:[friday:7]),Record(scores:[friday-1:3]),today:saturday,puzzles:puzzles)
    precondition(late.points == [0,0] && late.history.last?.scores == [3,2] && late.wonWeeks == ["1"])
}

// Card data stays in step, packs only hold cards that fit their remote or in-person theme,
// and every pack can roll every rarity.
do {
    let ids = Array(0..<115) + Array(115..<165)
    precondition(WeeklyPrizes.descriptions.count == 115 && WeeklyPrizes.topics.count == 100)
    precondition(WeeklyPrizes.finishes.count == 165)
    precondition([WeeklyPrizes.titles.count,WeeklyPrizes.challenges.count,WeeklyPrizes.flavors.count] == [50,50,50])
    for k in 0..<50 {
        precondition(WeeklyPrizes.flavors[k].count <= 52 && WeeklyPrizes.challenges[k].count <= 100, WeeklyPrizes.titles[k])
        precondition(!WeeklyPrizes.challenges[k].lowercased().contains("chess"), WeeklyPrizes.titles[k])
    }
    let names = WeeklyPrizes.titles + WeeklyPrizes.descriptions[0..<100].map { String($0.prefix { $0 != "." }) }
    precondition(Set(names).count == names.count)
    precondition(Set(WeeklyPrizes.challenges).count == 50)
    for (pack,pool) in WeeklyPrizes.pools.enumerated() {
        for id in pool { precondition(WeeklyPrizes.packFits(pack,id), "card \(id) in pack \(pack)") }
    }
    for id in ids { precondition(WeeklyPrizes.finishes[id] == (WeeklyPrizes.tier(id) == 0 ? "Satin" : WeeklyPrizes.finishes[id])) }
    for id in 115..<165 {
        let expected = ["Satin","Silver","Prism"][WeeklyPrizes.tier(id)]
        precondition(WeeklyPrizes.finishes[id] == expected && WeeklyPrizes.caption(id).contains(WeeklyPrizes.flavors[id-115]))
    }
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    var tiers = [[Int]](repeating:[0,0,0],count:4)
    for pack in 0..<4 {
        let book = WeeklyPrizes(chat:"pack\(pack)",defaults:store)
        book.grant((0..<600).map(String.init))
        for week in 0..<600 {
            let id = book.pull(String(week),pack:pack)!
            precondition(WeeklyPrizes.pools[pack].contains(WeeklyPrizes.base(id)))
            precondition(id < 100 || id >= 115 || WeeklyPrizes.alternateIDs.contains(WeeklyPrizes.base(id)))
            tiers[pack][WeeklyPrizes.tier(WeeklyPrizes.base(id))] += 1
        }
        precondition(book.pull("0",pack:pack) == nil)
    }
    for t in tiers { precondition(t[0] > 290 && t[0] < 430 && t[1] > 120 && t[1] < 240 && t[2] > 25 && t[2] < 100, "\(t)") }
    precondition(WeeklyPrizes(chat:"x",defaults:store).pull("1",pack:9) == nil)
}
// Opening a pack offers four different cards from that pack, saved until one is kept.
do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let book = WeeklyPrizes(chat:"pick",defaults:store)
    precondition(book.offer("1",pack:0) == nil)
    book.grant(["1","2"])
    for pack in 0..<4 {
        let other = WeeklyPrizes(chat:"pick\(pack)",defaults:store)
        other.grant(["9"])
        let four = other.offer("9",pack:pack)!
        precondition(four.count == 4 && Set(four.map(WeeklyPrizes.base)).count == 4)
        precondition(four.allSatisfy { WeeklyPrizes.pools[pack].contains(WeeklyPrizes.base($0)) && WeeklyPrizes.packFits(pack,$0) })
    }
    let four = book.offer("1",pack:2)!
    precondition(book.offer("1",pack:0) == four && book.offers["1"] == four)
    precondition(!book.choose("1",-5) && !book.choose("2",four[0]))
    precondition(book.choose("1",four[2]) && book.receipts["1"] == four[2])
    precondition(book.offers["1"] == nil && book.offer("1",pack:2) == nil && !book.choose("1",four[1]))
    precondition(book.receipts["2"] == -1)
}

// The 1.8 upgrade reopens every pack once and keeps every week won.
do {
    let suite = UUID().uuidString
    let store = UserDefaults(suiteName:suite)!
    defer { store.removePersistentDomain(forName:suite) }
    let a = WeeklyPrizes(chat:"duel.a",defaults:store), b = WeeklyPrizes(chat:"duel.b",defaults:store)
    a.grant(["0","1","2"]); b.grant(["1"])
    let first = a.pull("0")!
    _ = a.pull("1",pack:3)
    _ = b.pull("1",pack:1)
    a.mark(first)
    a.grant(["3"]); _ = a.offer("3",pack:0)
    store.set(["keep":1],forKey:"duel.a")
    WeeklyPrizes.reopenPacksOnce(store)
    precondition(a.receipts == ["0":-1,"1":-1,"2":-1,"3":-1] && b.receipts == ["1":-1])
    precondition(a.played.isEmpty && a.offers.isEmpty && store.dictionary(forKey:"duel.a") as? [String:Int] == ["keep":1])
    let again = a.pull("0")!
    WeeklyPrizes.reopenPacksOnce(store)
    precondition(a.receipts["0"] == again)
}
print("Passed review gating, card sync, Friday cutoff, pick-one-of-four and pack reset checks")

do {
    let start = Date(timeIntervalSince1970:1000)
    var r = Round(day:0)
    r.startClock(now:start)
    r = try JSONDecoder().decode(Round.self,from:JSONEncoder().encode(r))
    r.startClock(now:start.addingTimeInterval(1))
    let puzzle = puzzles(0)[0]
    for step in puzzle.steps {
        r.play(step.answers[0],puzzle:puzzle,now:start.addingTimeInterval(2.125))
    }
    r.startClock()
    precondition(r.started == nil && r.times == [2125,0,0])
    let first = Record(scores:[1:7],times:[1:[1000,3000,4000]])
    let second = Record(scores:[1:7],times:[1:[1001,2000,4000]])
    var synced = Record()
    synced.receive(second.url(today:3),today:3,puzzles:puzzles)
    synced.receive(first.url(today:1),today:3,puzzles:puzzles)
    precondition(synced.times == second.times)
    let timed = Standing(first,synced,today:3,puzzles:puzzles)
    let legacy = Standing(first,Record(scores:[1:7]),today:3,puzzles:puzzles)
    precondition(timed.points == [2,2] && legacy.points == [3,3])
    precondition(timed.elo == legacy.elo && timed.daily == legacy.daily)
    let partial = Record(scores:[1:3],times:[1:[1001,0,500]])
    precondition(Standing(first,partial,today:3,puzzles:puzzles).points == [3,1])
    precondition(Standing(partial,first,today:7,puzzles:puzzles).history.first?.scores == [1,3])
}
print("Passed weekly timer, resume, sync, legacy and Elo isolation checks")
