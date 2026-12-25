import Foundation

/// A local receipt for each completed weekly title. No new data goes into game links.
struct WeeklyPrizes {
    let chat: String
    var defaults: UserDefaults = .standard
    private var key: String { "weekly.prizes.1." + chat }
    var receipts: [String:Int] { defaults.dictionary(forKey: key) as? [String:Int] ?? [:] }
    private var playsKey: String { key + ".played" }
    var played: [String:Int] { defaults.dictionary(forKey: playsKey) as? [String:Int] ?? [:] }
    func mark(_ slot: Int, undo: Bool = false) {
        guard !chat.isEmpty, (0..<115).contains(slot) else { return }
        var entries = played
        let next = entries[String(slot), default: 0] + (undo ? -1 : 1)
        guard next >= 0, next <= receipts.values.filter({ $0 == slot }).count else { return }
        entries[String(slot)] = next
        defaults.set(entries, forKey: playsKey)
    }
    // Reserve -1 for a banked, unopened pack. Reopening a chat can't reroll it.
    func grant(_ weeks: [String]) {
        guard !chat.isEmpty else { return }
        var saved = receipts
        for week in weeks where saved[week] == nil { saved[week] = -1 }
        if saved != receipts { defaults.set(saved, forKey:key) }
    }
    // Original eight receipt IDs stay valid. Each base card has one chance in 100.
    static let alternateIDs = [0,1,2,3,8,9,10,11,12,13,4,5,6,64,65]
    static func base(_ slot: Int) -> Int {
        (100..<115).contains(slot) ? alternateIDs[slot-100] : slot
    }
    static func card(roll: Int, alternate: Bool = false) -> Int {
        if alternate, let index = alternateIDs.firstIndex(of:roll) { return 100 + index }
        return roll
    }
    func pull(_ week: String) -> Int? {
        var saved = receipts
        guard saved[week] == -1 else { return nil }
        let id = Self.card(roll:Int.random(in:0..<100), alternate:Int.random(in:0..<5) == 0)
        saved[week] = id
        defaults.set(saved, forKey:key)
        return id
    }
}

#if canImport(UIKit)
import Messages
import SwiftUI

import ImageIO

private func prizeMovie(_ id: Int) -> URL? {
    Bundle.main.url(forResource: "PrizeMotion\(id)", withExtension: "gif")
}

// Decode only the open prize. The binder and Reduce Motion use the static PNG.
private struct PrizeLoop: UIViewRepresentable {
    let id: Int
    let url: URL
    func makeUIView(context: Context) -> UIImageView {
        let image = UIImageView(image: UIImage(named:"Prize\(id)"))
        image.contentMode = .scaleAspectFit
        image.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        image.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return image }
        var frames: [UIImage] = []
        var duration: Double = 0
        for n in 0..<CGImageSourceGetCount(source) {
            guard let cg = CGImageSourceCreateImageAtIndex(source, n, nil) else { continue }
            let props = CGImageSourceCopyPropertiesAtIndex(source,n,nil) as? [String:Any]
            let gif = props?[kCGImagePropertyGIFDictionary as String] as? [String:Any]
            let delay = gif?[kCGImagePropertyGIFDelayTime as String] as? Double ?? 0.08
            let frame = UIImage(cgImage:cg)
            frames += Array(repeating:frame, count:max(1,Int((delay*12).rounded())))
            duration += delay
        }
        if !frames.isEmpty {
            image.animationImages = frames
            image.animationDuration = duration
            image.startAnimating()
        }
        return image
    }
    func updateUIView(_ uiView: UIImageView, context: Context) {}
    static func dismantleUIView(_ uiView: UIImageView, coordinator: ()) {
        uiView.stopAnimating()
        uiView.animationImages = nil
    }
}

private struct PrizeDisplay: View {
    let id: Int
    let finish: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        if let url = prizeMovie(id) {
            if reduce {
                Image("Prize\(id)").resizable().scaledToFit()
            } else {
                Color.clear.aspectRatio(380.0/528, contentMode:.fit)
                    .overlay(PrizeLoop(id:id,url:url).id(id))
            }
        } else {
            FoilPrize(id:id,finish:finish)
        }
    }
}

private struct FoilPrize: View {
    let id: Int
    let finish: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var tilt = CGSize.zero
    private var colors: [Color] {
        switch finish {
        case "Ghost": return [.clear,.cyan,.white,.clear]
        case "Ultimate": return [.clear,.orange,.yellow,.white,.clear]
        case "Sunburst": return [.clear,.yellow,.white,.orange,.clear]
        case "Starlight": return [.clear,.indigo,.mint,.white,.clear]
        default: return [.clear,.cyan,.purple,.pink,.yellow,.clear]
        }
    }
    var body: some View {
        Image("Prize\(id)").resizable().scaledToFit()
            .overlay {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let center = 0.5 + tilt.width / 170
                    let rare = finish == "Silver"
                    LinearGradient(colors:colors, startPoint:UnitPoint(x:center-0.35,y:0.36),
                                   endPoint:UnitPoint(x:center+0.35,y:0.65))
                        .opacity(finish == "Satin" ? 0.035 : 0.12 + Double(abs(tilt.width))/420)
                        .blendMode(.screen)
                        .frame(width:rare ? w*0.85 : w*0.96, height:rare ? h*0.37 : h*0.96)
                        .clipShape(RoundedRectangle(cornerRadius:rare ? 1 : 15))
                        .position(x:w*0.5,y:h*(rare ? 0.345 : 0.50))
                }.allowsHitTesting(false)
            }
            .rotation3DEffect(.degrees(reduce ? 0 : Double(tilt.width)/6),axis:(x:0,y:1,z:0))
            .rotation3DEffect(.degrees(reduce ? 0 : -Double(tilt.height)/8),axis:(x:1,y:0,z:0))
            .simultaneousGesture(DragGesture(minimumDistance:6).onChanged { drag in
                tilt = CGSize(width:max(-78,min(78,drag.translation.width)),height:max(-64,min(64,drag.translation.height)))
            }.onEnded { _ in withAnimation(reduce ? nil : .easeOut(duration:0.26)) { tilt = .zero } })
    }
}

private struct VictoryPack: View {
    let count: Int
    let pull: () -> Int?
    let finish: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var reward: Int?
    @State private var torn = false
    @State private var revealed = false
    @State private var arrived = false

    private var wrapper: some View {
        Image("VictoryPack").resizable().frame(width:144,height:216)
    }

    var body: some View {
        Button {
            guard reward == nil, let id = pull() else { return }
            reward = id
        } label: {
            VStack(spacing:6) {
                Label("Weekly victory",systemImage:"crown.fill").font(.headline)
                ZStack {
                    if let id = reward {
                        ForEach(0..<12,id: \.self) { index in
                            Image(systemName:"sparkle")
                                .foregroundStyle(index.isMultiple(of:2) ? Color.yellow : Color.mint)
                                .offset(y:revealed ? -124 : -52)
                                .rotationEffect(.degrees(Double(index)*30))
                                .opacity(revealed ? 0 : 1)
                                .animation(reduce ? nil : .easeOut(duration:0.58),value:revealed)
                        }
                        Image("Prize\(id)").resizable().scaledToFit().frame(height:202)
                            .shadow(color:.yellow.opacity(0.55),radius:10)
                            .scaleEffect(revealed ? 1 : 0.66)
                            .rotation3DEffect(.degrees(revealed ? 0 : 88),axis:(x:0,y:1,z:0))
                            .opacity(revealed ? 1 : 0)
                    }
                    wrapper.mask(alignment:.top) { Rectangle().frame(height:23) }
                        .offset(x:torn ? 55 : 0,y:torn ? -48 : 0)
                        .rotationEffect(.degrees(torn ? 16 : 0))
                        .opacity(torn ? 0 : 1)
                    wrapper.mask(alignment:.bottom) { Rectangle().frame(height:193) }
                        .offset(y:revealed ? 176 : 0)
                        .opacity(revealed ? 0 : 1)
                }
                .frame(maxWidth:.infinity).frame(height:232).clipped()
                .scaleEffect(arrived || reduce ? 1 : 0.65)
                .rotationEffect(.degrees(arrived || reduce ? 0 : -9))
                Text(reward == nil ? "Tap to open · \(count) ready" : (revealed ? "Added to your collection" : "Opening…"))
                    .font(.subheadline.bold())
            }.padding(12).background(Color.black.opacity(0.2),in:RoundedRectangle(cornerRadius:18))
        }
        .buttonStyle(.plain).disabled(reward != nil)
        .onAppear { withAnimation(reduce ? nil : .spring(duration:0.5,bounce:0.35)) { arrived = true } }
        .sensoryFeedback(.impact(weight:.light),trigger:torn)
        .sensoryFeedback(.success,trigger:revealed)
        .task(id:reward) {
            guard let id = reward else { return }
            if !reduce {
                withAnimation(.easeOut(duration:0.25)) { torn = true }
                try? await Task.sleep(for:.milliseconds(210))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration:0.48,bounce:0.24)) { revealed = true }
                try? await Task.sleep(for:.milliseconds(1040))
            }
            if !Task.isCancelled { finish(id) }
        }
    }
}

struct WinnerShelf: View {
    let chat: String
    let send: (Int) -> Void
    @State private var receipts: [String:Int] = [:]
    @State private var expanded = false
    @State private var selected: Int?
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var played: [String:Int] = [:]
    private let topics = ["Make plans", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Make plans", "Favors", "Mischief", "Favors", "Mischief", "Mischief", "Mischief", "Mischief", "Counters", "Make plans", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Favors", "Favors", "Mischief", "Favors", "Favors", "Mischief", "Favors", "Mischief", "Mischief", "Favors", "Favors", "Favors", "Mischief", "Favors", "Favors", "Favors", "Favors", "Mischief", "Favors", "Make plans", "Favors", "Make plans", "Make plans", "Counters", "Mischief", "Make plans", "Make plans", "Counters", "Make plans", "Make plans", "Favors", "Make plans", "Favors", "Make plans", "Make plans", "Make plans", "Favors", "Make plans", "Make plans", "Make plans", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Favors", "Long distance", "Counters", "Counters", "Long distance", "Make plans", "Long distance", "Make plans", "Make plans", "Counters", "Make plans", "Counters", "Long distance", "Counters", "Counters", "Counters", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans"]
    private let descriptions = [
        "Fork Service. The knight ordered two mains. We’re going out to eat. Order for each other, allergies respected.",
        "Blunder Hotline. Your queen has blocked your number. Leave me a voicemail reporting your last mistake as breaking news.",
        "Pawn Star. Dropped one single. Promoted to queen. I pick your stage name. Give me a ten-second award speech.",
        "Castle Listing. Two beds. Zero escape squares. Sell me your couch like it’s a luxury penthouse. Show the views.",
        "Knight School. Graduated with straight L’s. Teach me something in 30 seconds. I get to ring the school bell.",
        "Bishop’s Receipt. I wrote off the entire diagonal. Read your last grocery receipt to me like a breakup letter.",
        "Royal Roast. Heavy is the head that lost in six. Give my shoes a one-star review. I get a rebuttal.",
        "The Coronation. The crowd goes mild. Invent a holiday for us. Pick a date and start one absurd tradition.",
        "Passing Pawn. Ran past the sign that said STOP. On your way over, pick up my usual snack. I’ll cover it.",
        "Queen’s Gambed. She sacrificed her alarm for nine more minutes. For one minute, answer my questions like royalty under oath.",
        "Rook Ride. The meter runs in straight lines. Walk me home after our next hangout. I pick the scenic route.",
        "Slant Forecast. A 90% chance of sideways rain. Send me the weather forecast from inside your fridge.",
        "Air Horse. Landing gear moves in an L. Give a safety briefing before either of us sits down.",
        "Witness Protection. The king is a very convincing lamp. I give you an alias. Stay undercover for our next three texts.",
        "Heavy Promotion. Nobody mentioned how much the crown weighs. Pitch me a promotion for the least useful thing you own.",
        "Denied. My lawyer says absolutely not. Cancel the card you just got. Send this as the ruling.",
        "Moat Float. The castle came with a water feature. Take drinks to the nearest water and stay until we spot a dog.",
        "Side Profile. The camera added ten diagonals. I pick a celebrity. Recreate their profile pic with household junk.",
        "Horse Whisperer. The audiobook is just coconut noises. Send a voice note neighing a hit song. I get three guesses.",
        "Studio Pawn. One square. Plenty of natural light. Record my walk-on music using only kitchen utensils.",
        "Drama Queen. She died in act one and took six bows. I pick a boring text. Perform it like the end of a soap opera.",
        "Corner Kick. The rook has been training here all game. Commentate on me making a snack like it’s a cup final.",
        "Holy Smoke. Made a whole rook disappear. Mostly mine. Give the last thing you burned a proper eulogy.",
        "Night Patrol. The hoofprints are coming from inside the house. Report suspicious activity in your kitchen. Interview the spoon.",
        "Check, Please. His Majesty forgot his royal wallet. Ice cream this week. You’re buying my scoop.",
        "One Small Step. One giant leap would be illegal. Keep me company for the first ten minutes of a chore I hate.",
        "Disco Check. She can move in every direction but on beat. I control the music for one song. You supply the choreography.",
        "Open File. The door was open. He went through the wall. Find that link I keep asking you for. Pin it for both of us.",
        "Sunday School. Nobody passed the straight-line test. Teach me your easiest dinner and stay until I get it right.",
        "Unstable. Three legs over the edge. Still theory. Stack five random things. Give me a tour before they fall.",
        "King of Cushions. The throne has swallowed another remote. Set up the sofa for movie night. I want the good pillow.",
        "Pawn Portrait. The artist added a chin for free. Draw me with your eyes shut. Sign it like it’s worth millions.",
        "Wrong Number. Sorry, this is the other queen. Call me as a wrong number. Keep me on the line for a minute.",
        "Castle Tax. Windows are charged by the square. You’re on coffee duty next time. I’ll bring pastries.",
        "Bishop Pair. They have never once stood on the same color. Come with me on one dull errand. You get full aux rights.",
        "Knight Shift. His band only plays covers of Neighoncé. Take the late shift. Help me pick tomorrow’s outfit tonight.",
        "Participation King. Survived by being legally uncatchable. Make me a trophy for a skill I absolutely do not have.",
        "Pawn Break. Wakes up only for en passant. Pull me away from my desk for a ten-minute snack break.",
        "Royal Flush. The palace roof is technically a sieve. I cook. You take the dishes, including the scary pan.",
        "Tower Control. Permission denied. Tower took off anyway. I pick the day. You find a place that actually takes bookings.",
        "Fast Bishop. Ran a mile. Ended up one block over. Save me a seat and guard it like your life depends on it.",
        "Trojan Who?. The moustache fooled absolutely everyone. Hide an awful pun in our chat today. I have to catch it.",
        "Deep Blue. The engine has entered the kiddie pool. Make me a three-song playlist to get through a rough morning.",
        "Bait Taken. The worm was worth nine points. Pick a new snack each. Blind taste test. Loser does cleanup.",
        "Bench Bishop. All that training and still no lateral movement. Be my practice audience for five minutes. Ask one hard question.",
        "Photo Finish. Lost by a nose. A very large nose. Race to find the worst souvenir in town. Photos only.",
        "Missing Crown. Last seen directly above the eyebrows. Hit a thrift shop. Find each other an outfit fit for a royal scandal.",
        "Double Trouble. There are two defendants now. Play this back. Whatever you asked me to do, we do together.",
        "Stand-Up Tower. His delivery is a little wooden. You owe me one minute of stand-up about a topic I choose.",
        "Skewer Special. Chef says the king comes off first. Make dinner together. Everything has to fit on a stick.",
        "Offside. The referee is still looking for the rulebook. Try a sport we’re both bad at. First to score invents a rule.",
        "Emergency Exit. The door was here all along. Swap a public dare for a private performance just for you.",
        "Gravity Gambit. Traded material for a closer look at the rug. Meet at a park. Make paper planes and settle who flies farther.",
        "Queen’s English. Today’s lesson is the royal we. Make tea and argue over which biscuit would survive a shipwreck.",
        "Rocket Rook. Three, two, one, file A. Find us a free thing to do this weekend. Send two options.",
        "Stable Income. Rent is due in carrots. Ten minutes, $5 each. Find each other a gift in the same store.",
        "Dear Opponent. The surrender letter has a typo. We play on. Send me a pep talk I can play before my next big thing.",
        "Hold Music. Your promotion is important to us. Play a song each on our next walk. No skips, even the long intro.",
        "Royal Blueprint. Commissioned a palace. Got a hat. Plan a day out together using only places one of us has never been.",
        "Tower Defense. A staring contest between buildings. Build a blanket fort. Order takeout and eat inside.",
        "Best Supporting. Was in the background for 38 moves. Help me rehearse one awkward call. You play the other person.",
        "Parking Ticket. Parked across three squares and a sidewalk. Park a mile early and walk the rest together. Bring snacks.",
        "King Size Solo. The national anthem has a kazoo break. Sing a duet with me. Whoever cracks first sings both parts.",
        "Queen’s Carriage. Five stars. Driver survived the opening. Hop on a bus together for three stops. Explore wherever we land.",
        "Castle Siesta. Drawbridge up. Do not disturb. Fifteen-minute call this week. No agenda. Pajamas encouraged.",
        "Flying Bishop. The diagonal goes all the way to departures. Give me a video tour of your block. I’ll show you mine.",
        "Hay Cuisine. Farm to table in a single leap. Cook the same recipe on video. Compare the damage.",
        "Panic at the Board. The king has requested a stunt double. Play an online horror game with me. First scream picks round two.",
        "Promote Me. Pulled a queen out of a very small hat. Swap résumés on a call and interview each other for fake jobs.",
        "Palace Break. The getaway driver is a pawn. Video lunch tomorrow. Both of us eat away from our desks.",
        "Cold Case. Detective found two fingerprints and a draw. Find an unsolved mystery online. Call me with your wildest theory.",
        "Diagonal Disco. Two left feet. Both on dark squares. Build a shared dance playlist live. Take turns adding songs.",
        "Sea Horse. Technically this is a different sport. Watch an ocean livestream with me. Name every fish that passes.",
        "Royal Photobomb. The pawn asked for one nice picture. Join a video call disguised as me. I’ll come as you.",
        "Tiny Tackle. Wanted a minnow. Hooked the monarchy. Play online mini golf with me. Loser records a concession speech.",
        "Carry Job. The rest of the team is marked fragile. Help carry my groceries. Take first pick of the snacks.",
        "Rook Sprint. The finish line is around a corner. Disaster. Set a five-minute timer on video. Race to clear our desks.",
        "Reverse. Read the fine print backwards. Nice try. You do the dare you just sent me.",
        "Rain Check. Delayed by one small moon. Move this plan by one week. Send me two new times.",
        "Hide the King. He wore a napkin. The rook saw everything. Hide an object in your video background. I get ten questions.",
        "Last Rank FC. A promotion decided on penalties. Take a ball to the park. Make goalposts out of our shoes.",
        "Queen’s Quarters. The guest room is also the dungeon. Swap room tours on video. Pick one thing for each other to move.",
        "Leaning Tower. The architect blames the time control. Build rival towers out of snacks. Eat the loser.",
        "Expense Report. All 64 squares were a business trip. Split one ridiculous dessert. Rate it like we’re expensing it.",
        "House Rules. The student writes the exam. I’ll do your dare, but I get to pick the props and the music.",
        "King’s Gambit. Traded the royal budget for crayons. Flip a coin for every decision on our next hangout. Best of one.",
        "First Move. After you, your majesty. Show me how it’s done first. Then I’ll take my turn.",
        "Queen Live. Sold out the stadium. Captured the band. Host a private karaoke call. We each get one veto and one encore.",
        "Takeout Clause. Delivery beats chivalry. Swap cooking duty for takeout. We each cover our own order.",
        "Secret Veto. A very classified objection. I veto one detail of your plan. You get to replace it.",
        "Plot Twist. Nobody read act two. Keep the date. Swap who plans the whole thing.",
        "Banquet Blitz. The king has eaten both clocks. Cook a three-course meal together using only convenience store food.",
        "People’s Pawn. Won by a landslide of eight tiny votes. Swap hometown tours. Show me a place you loved as a kid, then mine.",
        "Royal Ball. Strict dress code. No square dancing. Learn one dance together tonight. Film the first and last attempts.",
        "Fort Kickback. No bishops allowed without a password. Host a pajama premiere. Make tickets, popcorn and a terrible trailer.",
        "The Grand Diagonal. The understudy stole the entire show. Draw a line across town. Spend Saturday hitting three stops on it.",
        "Knight Out. The horse booked a table for two knights. Plan our next night out. Tell me only when and what shoes to wear.",
        "Universe Champion. Earth conceded. Mars wants a rematch. Hold a tiny Olympics. We each invent two events and make a medal.",
        "Promotion Party. Even the captured pieces got wristbands. Celebrate a win we never toasted. Pick a night and make a cake.",
        "Royal Collection. The museum had to add a new wing. Recreate an old photo of us. Match the clothes, pose and bad hair.",
        "Fork Service. The knight ordered two mains. We’re going out to eat. Order for each other, allergies respected.",
        "Blunder Hotline. Your queen has blocked your number. Leave me a voicemail reporting your last mistake as breaking news.",
        "Pawn Star. Dropped one single. Promoted to queen. I pick your stage name. Give me a ten-second award speech.",
        "Castle Listing. Two beds. Zero escape squares. Sell me your couch like it’s a luxury penthouse. Show the views.",
        "Passing Pawn. Ran past the sign that said STOP. On your way over, pick up my usual snack. I’ll cover it.",
        "Queen’s Gambed. She sacrificed her alarm for nine more minutes. For one minute, answer my questions like royalty under oath.",
        "Rook Ride. The meter runs in straight lines. Walk me home after our next hangout. I pick the scenic route.",
        "Slant Forecast. A 90% chance of sideways rain. Send me the weather forecast from inside your fridge.",
        "Air Horse. Landing gear moves in an L. Give a safety briefing before either of us sits down.",
        "Witness Protection. The king is a very convincing lamp. I give you an alias. Stay undercover for our next three texts.",
        "Knight School. Graduated with straight L’s. Teach me something in 30 seconds. I get to ring the school bell.",
        "Bishop’s Receipt. I wrote off the entire diagonal. Read your last grocery receipt to me like a breakup letter.",
        "Royal Roast. Heavy is the head that lost in six. Give my shoes a one-star review. I get a rebuttal.",
        "Castle Siesta. Drawbridge up. Do not disturb. Fifteen-minute call this week. No agenda. Pajamas encouraged.",
        "Flying Bishop. The diagonal goes all the way to departures. Give me a video tour of your block. I’ll show you mine."
]
    private let finishes = ["Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Ghost", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Ultimate", "Prism", "Starlight", "Sunburst", "Ghost", "Ultimate", "Prism", "Starlight", "Sunburst", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver"]
    private var slots: [Int] {
        (0..<100).flatMap { i -> [Int] in
            if let index = WeeklyPrizes.alternateIDs.firstIndex(of:i), count(100+index) > 0 {
                return [i,100+index]
            }
            return [i]
        }
    }
    private var packs: [String] { receipts.keys.filter { receipts[$0] == -1 }.sorted { (Int($0) ?? 0) < (Int($1) ?? 0) } }
    private var book: WeeklyPrizes { WeeklyPrizes(chat:chat) }
    private func count(_ i: Int) -> Int { receipts.values.filter { $0 == i }.count }
    private var total: Int { Set(receipts.values.filter { $0 >= 0 }.map(WeeklyPrizes.base)).count }
    private var tint: Color { lime }
    private var ink: Color { Color(red:0.14,green:0.11,blue:0.20) }
    var body: some View {
        VStack(spacing:10) {
            Button {
                expanded.toggle()
                selected = nil
            } label: {
                HStack {
                    Image(systemName:"crown.fill")
                    Text("Weekly prizes").font(.headline)
                    Spacer()
                    Text("\(total) / 100").monospacedDigit()
                    Image(systemName:expanded ? "chevron.up" : "chevron.down")
                }.padding(14).background(tint,in:RoundedRectangle(cornerRadius:16)).foregroundStyle(ink)
            }.buttonStyle(.plain)
            if let next = packs.first {
                VictoryPack(count:packs.count, pull:{ book.pull(next) }) { id in
                    receipts = book.receipts
                    withAnimation(reduce ? nil : .spring(duration:0.35)) {
                        expanded = true
                        selected = id
                    }
                }.id(next)
            }
            if expanded || !packs.isEmpty {
                Text("Lead on points when Friday ends (Central time) to earn one card pack in this duel. Ties earn none.").font(.subheadline).multilineTextAlignment(.center)
                Text("Common 60% · Rare 30% · Legendary 10%")
                    .font(.caption.bold()).minimumScaleFactor(0.8)
            }
            if expanded {
                Text("15 cards can appear with alternate art · 20% chance on those cards").font(.caption)
                if let id = selected {
                    Text(finishes[id] + (id >= 100 ? " · Alternate art" : "") + (prizeMovie(id) == nil ? " · Drag to tilt" : (reduce ? "" : " · Animated"))).font(.caption.bold())
                    PrizeDisplay(id:id,finish:finishes[id]).frame(maxWidth:310)
                        .accessibilityLabel(descriptions[id]).id(id)
                        .transition(.scale(scale:0.65).combined(with:.opacity))
                    let topic = topics[WeeklyPrizes.base(id)]
                    let used = played[String(id), default: 0]
                    let remaining = count(id) - used
                    Text("\(topic) · \(remaining) left").font(.subheadline.bold())
                    if remaining > 0 {
                        Button { send(id) } label: {
                            Label(topic == "Counters" ? "Reply with counter" : "Play in Messages", systemImage:"bubble.left.fill")
                                .font(.headline).padding(12).background(tint,in:Capsule()).foregroundStyle(ink)
                        }.buttonStyle(.plain)
                        Text("Tap Send, then mark it played here. Friends can counter or pass.").font(.caption)
                    }
                    HStack {
                        if remaining > 0 {
                            Button("Mark played") { book.mark(id); played = book.played }
                        }
                        if used > 0 {
                            Button("Undo play") { book.mark(id, undo:true); played = book.played }
                        }
                    }.buttonStyle(.bordered)
                    if used > 0 { Text("Played on this device · Kept in your collection").font(.caption) }
                }
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:4),spacing:10) {
                    ForEach(slots,id:\.self) { i in
                        let copies = count(i)
                        Button { selected = i } label: {
                            VStack(spacing:3) {
                                if copies > 0 {
                                    Image("Prize\(i)").resizable().scaledToFit()
                                        .opacity(played[String(i), default: 0] >= copies ? 0.45 : 1)
                                } else {
                                    RoundedRectangle(cornerRadius:8).fill(ink).aspectRatio(380.0/528,contentMode:.fit)
                                        .overlay(Image(systemName:"lock.fill").foregroundStyle(tint))
                                }
                                Text(String(format:"%03d",WeeklyPrizes.base(i)+1) + (i >= 100 ? "★" : "") + (copies > 1 ? " ×\(copies)" : "")).font(.caption.monospacedDigit())
                            }
                        }.disabled(copies == 0).buttonStyle(.plain)
                        .accessibilityLabel(copies == 0 ? "Card \(i+1), locked" : descriptions[i] + ", \(copies) copies")
                    }
                }
            }
        }.onAppear { receipts = book.receipts; played = book.played }
    }
}

@MainActor
func composePrize(_ id: Int, in conversation: MSConversation?) {
    guard let conversation else { return }
    if let url = prizeMovie(id) {
        conversation.insertAttachment(url, withAlternateFilename:"Weekly-prize.gif", completionHandler:nil)
        return
    }
    guard let data = UIImage(named:"Prize\(id)")?.pngData() else { return }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("prize-\(id).png")
    do {
        try data.write(to:url,options:.atomic)
        conversation.insertAttachment(url, withAlternateFilename:"Weekly-prize.png", completionHandler:nil)
    } catch { return }
}
#endif
