// Scripted simulator playthrough. scripts/playthrough.sh compiles this with the extension
// sources into a throwaway simulator app, plays today's set and captures each screen.
import SwiftUI
import UIKit

@MainActor var failures: [String] = []
@MainActor func check(_ ok: Bool, _ message: String) {
    print((ok ? "PASS " : "FAIL ") + message)
    if !ok { failures.append(message) }
}

@main
final class Playthrough: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        self.window = window
        Task { @MainActor in
            await Script(window: window).run()
            let out = Script.folder.appendingPathComponent("result.txt")
            try? (failures.isEmpty ? "PASS\n" : failures.joined(separator: "\n") + "\n").write(to: out, atomically: true, encoding: .utf8)
            exit(failures.isEmpty ? 0 : 1)
        }
        return true
    }
}

@MainActor struct Script {
    let window: UIWindow
    static let folder: URL = {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("playthrough")
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    func shot<V: View>(_ name: String, height: CGFloat = 844, _ view: V) async {
        window.frame = CGRect(x: 0, y: 0, width: 390, height: height)
        let host = UIHostingController(rootView: ZStack { pine.ignoresSafeArea(); view }
            .foregroundStyle(.white).tint(lime).environment(\.colorScheme, .dark))
        window.rootViewController = host
        host.view.frame = window.bounds
        try? await Task.sleep(for: .milliseconds(1200))
        let image = UIGraphicsImageRenderer(bounds: host.view.bounds).image { _ in
            host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true)
        }
        try? image.pngData()?.write(to: Self.folder.appendingPathComponent(name + ".png"))
        print("SHOT " + name)
    }

    func save(_ image: UIImage, _ name: String) {
        try? image.pngData()?.write(to: Self.folder.appendingPathComponent(name + ".png"))
    }

    func sheet(_ ids: [Int], _ name: String) {
        let w: CGFloat = 190, h: CGFloat = 264, cols = 8
        let rows = (ids.count + cols - 1) / cols
        let image = UIGraphicsImageRenderer(size: CGSize(width: w * CGFloat(cols), height: h * CGFloat(rows))).image { _ in
            for (n, id) in ids.enumerated() {
                cardImage(id).draw(in: CGRect(x: CGFloat(n % cols) * w, y: CGFloat(n / cols) * h, width: w, height: h))
            }
        }
        save(image, name)
    }

    func run() async {
        UserDefaults.standard.removePersistentDomain(forName: Bundle.main.bundleIdentifier!)
        let game = Game()
        game.key = "duel.playthrough"
        game.expanded = true
        let today = game.today
        let set = Schedule.puzzles(today)

        await shot("01-lobby-fresh", height: 1500, Home(game: game))

        // The friend played first and shared a card with their moves.
        var friendRound = Round(day: today)
        for (i, p) in set.enumerated() {
            friendRound.reviewing = false
            if i == 1 { friendRound.play(p.steps[0].legal.first { !p.steps[0].answers.contains($0) }!, puzzle: p) }
            else { for s in p.steps { friendRound.play(s.answers[0], puzzle: p) } }
        }
        var friend = Record(scores: [today - 1: 6, today: friendRound.mask], attempts: [today: friendRound.moves!])
        game.match.friend.receive(friend.url(today: today), today: today)
        friend = game.match.friend
        check(friend.attempts?[today] != nil, "friend's moves arrive with their card")
        check(Review.days(mine: game.match.mine, today: today).isEmpty, "nothing to review before playing")
        check(Review.friend(game.match.friend, mine: game.match.mine, day: today, index: 0).isEmpty, "friend's moves hidden before finishing")
        await shot("02-lobby-friend-first", height: 1500, Home(game: game))
        game.expanded = false
        await shot("03-compact", height: 320, Home(game: game))
        game.expanded = true

        game.start()
        await shot("04-board-puzzle-1", Home(game: game))
        for s in set[0].steps { game.play(s.answers[0]) }
        check(game.round.results == [true] && game.round.reviewing, "solving puzzle 1 shows its review")
        await shot("05-board-puzzle-1-solved", Home(game: game))
        game.round.reviewing = false
        let wrong = set[1].steps[0].legal.first { !set[1].steps[0].answers.contains($0) }!
        game.play(wrong)
        check(game.round.results == [true, false], "a legal miss ends puzzle 2")
        check(Review.friend(game.match.friend, mine: game.match.mine, day: today, index: 1).isEmpty, "friend's line still hidden mid-set")
        await shot("06-board-puzzle-2-missed", Home(game: game))
        game.round.reviewing = false
        for s in set[2].steps { game.play(s.answers[0]) }
        check(game.done && game.match.mine.scores[today] == 5, "finishing banks the result")
        check(Review.days(mine: game.match.mine, today: today) == [today], "today opens for review once finished")
        check(Review.friend(game.match.friend, mine: game.match.mine, day: today, index: 1) == friendRound.moves![1], "friend's line opens after finishing")
        await shot("07-board-done", Home(game: game))
        game.playing = false
        await shot("08-lobby-done", height: 1700, Home(game: game))

        for mode in 0...3 {
            await shot("09-review-today-\(["you", "friend", "solution", "retry"][mode])", DayReview(game: game, close: {}, day: today, index: 1, mode: mode))
        }

        // An earlier day with both results, but the friend's moves came on an older card.
        game.match.mine.scores[today - 1] = 3
        game.match.mine.attempts?[today - 1] = Schedule.puzzles(today - 1).map { [$0.steps[0].answers[0]] }
        game.save()
        check(Review.days(mine: game.match.mine, today: today) == [today, today - 1], "past days are listed newest first")
        await shot("10-review-past-you", DayReview(game: game, close: {}, day: today - 1))
        await shot("11-review-past-friend", DayReview(game: game, close: {}, day: today - 1, mode: 1))

        // Weekly titles bank sealed packs, one per week won.
        let book = WeeklyPrizes(chat: game.key)
        book.grant(["0", "1", "2", "3"])
        await shot("12-shelf-packs", height: 2300, Home(game: game))
        var pulled: [Int] = []
        for pack in 0..<4 {
            if let id = book.pull(String(pack), pack: pack) { pulled.append(id) }
        }
        check(pulled.count == 4 && pulled.enumerated().allSatisfy { WeeklyPrizes.pools[$0.offset].contains(WeeklyPrizes.base($0.element)) }, "each pack draws from its own pool")
        await shot("13-shelf-collection", height: 2600, ScrollView { WinnerShelf(chat: game.key, expanded: true, selected: pulled[0]) { _ in } .padding() }.background(pine))
        await shot("14-shelf-expansion-card", height: 1400, ScrollView { WinnerShelf(chat: "duel.expansion", expanded: true, selected: 155) { _ in }.padding() }.background(pine))

        // A pack opened but not kept shows its four cards straight away.
        let picker = WeeklyPrizes(chat: "duel.picker")
        picker.grant(["7"])
        let four = picker.offer("7", pack: 1) ?? []
        check(four.count == 4 && Set(four.map(WeeklyPrizes.base)).count == 4, "a pack offers four different cards")
        await shot("15-pack-pick", height: 1500, ScrollView { WinnerShelf(chat: "duel.picker") { _ in }.padding() }.background(pine))
        let unopened = WeeklyPrizes(chat: "duel.unopened")
        unopened.grant(["7"])
        await shot("16-pack-choose", height: 1100, ScrollView { WinnerShelf(chat: "duel.unopened") { _ in }.padding() }.background(pine))
        UserDefaults.standard.removeObject(forKey: WeeklyPrizes.reopenMarker)
        WeeklyPrizes.reopenPacksOnce()
        check(book.receipts.values.allSatisfy { $0 == -1 } && book.receipts.count == 4, "upgrade reopens every pack and keeps the weeks")

        sheet(Array(0..<40), "20-cards-original-1")
        sheet(Array(40..<100), "21-cards-original-2")
        sheet(Array(100..<115), "22-cards-alternate")
        sheet(Array(115..<140), "23-cards-expansion-remote")
        sheet(Array(140..<165), "24-cards-expansion-in-person")
        save(cardImage(115), "25-card-101")
        save(cardImage(130), "26-card-116-rare")
        save(cardImage(135), "27-card-121-legendary")
        save(cardImage(160), "28-card-146-legendary")
        for id in 115..<165 { check(cardImage(id).size == CGSize(width: 380, height: 528), "card \(id - 14) renders") }
        save(Game.bubble(played: false), "30-bubble-invite")
        save(Game.bubble(played: true), "31-bubble-result")
    }
}
