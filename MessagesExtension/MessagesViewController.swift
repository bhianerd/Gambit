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
    init() { WeeklyPrizes.reopenPacksOnce() }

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
        if let times = round.times {
            if match.mine.times == nil { match.mine.times = [:] }
            match.mine.times?[today] = times
        }
        if match.mine.attempts == nil { match.mine.attempts = [:] }
        match.mine.attempts?[today] = round.moves
    }
    // The message bubble uses the card palette: ink, mint trim, cream type and the board knight.
    static func bubble(played: Bool, day: Int = Schedule.day()) -> UIImage {
        let size = CGSize(width:320,height:140)
        let ink = UIColor(red:0.153,green:0.125,blue:0.212,alpha:1)
        let mint = UIColor(red:0.40,green:0.85,blue:0.73,alpha:1)
        let paper = UIColor(red:1,green:0.96,blue:0.85,alpha:1)
        let renderer = ImageRenderer(content:ChessPiece(kind:"N").frame(width:104,height:104))
        renderer.scale = 3
        let knight = renderer.uiImage
        return UIGraphicsImageRenderer(size:size).image { context in
            ink.setFill()
            context.fill(CGRect(origin:.zero,size:size))
            mint.setStroke()
            let trim = UIBezierPath(roundedRect:CGRect(x:7,y:7,width:306,height:126),cornerRadius:16)
            trim.lineWidth = 4
            trim.stroke()
            mint.withAlphaComponent(0.16).setFill()
            UIBezierPath(ovalIn:CGRect(x:200,y:22,width:98,height:98)).fill()
            knight?.draw(in:CGRect(x:197,y:16,width:104,height:104))
            let rounded = UIFont.systemFont(ofSize:36,weight:.heavy).fontDescriptor.withDesign(.rounded)!
            ("Gambit" as NSString).draw(at:CGPoint(x:24,y:24),withAttributes:[.font:UIFont(descriptor:rounded,size:36),.foregroundColor:paper])
            // The game day is Chicago time, whatever the phone's time zone.
            var style = Date.FormatStyle.dateTime.weekday(.wide).month().day()
            style.timeZone = Schedule.calendar.timeZone
            let label = Schedule.calendar.date(byAdding:.day,value:day,to:Schedule.origin)!.addingTimeInterval(12*3600).formatted(style)
            (label.uppercased() as NSString).draw(at:CGPoint(x:26,y:72),withAttributes:[.font:UIFont.systemFont(ofSize:12,weight:.bold),.foregroundColor:mint,.kern:1.4])
            for i in 0..<3 {
                let rect = CGRect(x:26+CGFloat(i)*26,y:96,width:20,height:20)
                // Never show which puzzles were solved: the friend may not have played yet.
                if played {
                    mint.setFill()
                    UIBezierPath(ovalIn:rect).fill()
                } else {
                    paper.withAlphaComponent(0.25).setStroke()
                    let ring = UIBezierPath(ovalIn:rect.insetBy(dx:1.5,dy:1.5))
                    ring.lineWidth = 2
                    ring.stroke()
                }
            }
        }
    }
    func share() {
        refresh()
        guard let host, let chat = host.activeConversation, !key.isEmpty else { return }
        if done { bankRound(); save() }
        let message = MSMessage()
        let card = MSMessageTemplateLayout()
        card.caption = done ? "♞  Gambit · Three played" : "♞  Gambit · Let's duel"
        card.subcaption = done ? "Can you beat my score?" : "Three chess tactics a day · One weekly title"
        card.image = Game.bubble(played:done,day:today)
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
