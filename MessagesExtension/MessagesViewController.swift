import Messages
import SwiftUI

struct Match: Codable {
    var mine = Record()
    var friend = Record()
}

@MainActor final class Game: ObservableObject {
    @Published var match = Match()
    @Published var round = Round(day: Schedule.day())
    @Published var playing = false
    @Published var expanded = false
    @Published var note = ""
    @Published var key = ""
    weak var host: MessagesViewController?
    var today: Int { round.day }
    var done: Bool { round.results.count == 3 }
    var standings: Standing { Standing(match.mine,match.friend,today:today) }
    private let defaults = UserDefaults.standard

    private func bankWeeklyPrizes() {
        WeeklyPrizes(chat:self.key).grant(standings.wonWeeks)
    }

    func connect(_ conversation: MSConversation, message: MSMessage?) {
        guard conversation.remoteParticipantIdentifiers.count == 1 else { key = ""; return }
        let peer = conversation.remoteParticipantIdentifiers[0]
        let id = "duel." + peer.uuidString
        if key != id {
            key = id
            playing = false
            note = ""
            match = defaults.data(forKey:id).flatMap { try? JSONDecoder().decode(Match.self,from:$0) } ?? Match()
            round = defaults.data(forKey:"daily").flatMap { try? JSONDecoder().decode(Round.self,from:$0) } ?? Round(day:Schedule.day())
        }
        bankWeeklyPrizes()
        refresh()
        if let message, message.senderParticipantIdentifier == peer, let url = message.url {
            match.friend.receive(url,today:today)
            save()
        }
    }
    func refresh() {
        if today != Schedule.day() {
            playing = false
            round = Round(day:Schedule.day())
            note = ""
            save()
        }
    }
    func save() {
        guard !key.isEmpty else { return }
        bankWeeklyPrizes()
        defaults.set(try? JSONEncoder().encode(round),forKey:"daily")
        defaults.set(try? JSONEncoder().encode(match),forKey:key)
    }
    func start() {
        refresh()
        playing = !done || round.reviewing
        host?.requestPresentationStyle(.expanded)
    }
    func play(_ move: String) {
        guard today == Schedule.day() else { refresh(); return }
        guard !done else { return }
        round.play(move,puzzle:Schedule.puzzles(today)[round.results.count])
        if done { bankRound() }
        save()
    }
    private func bankRound() {
        match.mine.scores[today] = round.mask
        if match.mine.attempts == nil { match.mine.attempts = [:] }
        match.mine.attempts?[today] = round.moves
    }
    func share() {
        refresh()
        guard let host, let chat = host.activeConversation, !key.isEmpty else { return }
        if done { bankRound(); save() }
        let message = MSMessage()
        let card = MSMessageTemplateLayout()
        card.caption = done ? "♞  Gambit · Three played" : "♞  Gambit · Let's duel"
        card.subcaption = done ? "Can you beat my score?" : "Three chess tactics a day · One weekly title"
        let renderer = UIGraphicsImageRenderer(size: CGSize(width:320,height:140))
        card.image = renderer.image { context in
            UIColor(red:0.05,green:0.19,blue:0.17,alpha:1).setFill()
            context.fill(CGRect(x:0,y:0,width:320,height:140))
            let lime = UIColor(red:0.91,green:0.99,blue:0.52,alpha:1)
            ("♞" as NSString).draw(at:CGPoint(x:203,y:9),withAttributes:[.font:UIFont.systemFont(ofSize:96),.foregroundColor:lime])
            ("Gambit" as NSString).draw(at:CGPoint(x:20,y:36),withAttributes:[.font:UIFont.boldSystemFont(ofSize:38),.foregroundColor:UIColor.white])
            let label = Date().formatted(.dateTime.weekday(.wide).month().day())
            (label as NSString).draw(at:CGPoint(x:22,y:86),withAttributes:[.font:UIFont.systemFont(ofSize:15),.foregroundColor:lime])
        }
        message.layout = card
        message.url = match.mine.url(today:today)
        message.summaryText = card.caption
        chat.insert(message) { [weak self] error in
            DispatchQueue.main.async {
                if let error { self?.note = error.localizedDescription }
                else { self?.note = "Tap Send in Messages."; self?.host?.requestPresentationStyle(.compact) }
            }
        }
    }
}

final class MessagesViewController: MSMessagesAppViewController {
    private let game = Game()
    override func viewDidLoad() {
        super.viewDidLoad()
        game.host = self
        let child = UIHostingController(rootView: Home(game:game))
        addChild(child)
        child.view.frame = view.bounds
        child.view.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        view.addSubview(child.view)
        child.didMove(toParent:self)
    }
    override func willBecomeActive(with conversation: MSConversation) {
        game.expanded = presentationStyle == .expanded
        game.note = ""
        game.connect(conversation,message:conversation.selectedMessage)
    }
    override func didReceive(_ message: MSMessage, conversation: MSConversation) {
        game.connect(conversation,message:message)
    }
    override func didSelect(_ message: MSMessage, conversation: MSConversation) {
        game.connect(conversation,message:message)
    }
    override func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        game.expanded = presentationStyle == .expanded
    }
}
