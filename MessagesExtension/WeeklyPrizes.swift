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
        guard !chat.isEmpty, (0..<165).contains(slot) else { return }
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
    // Original receipt IDs stay valid. Each of these 15 cards has a one-in-five chance of alternate art.
    static let alternateIDs = [0,1,2,3,8,9,10,11,12,13,4,5,6,64,65]
    static func base(_ slot: Int) -> Int {
        (100..<115).contains(slot) ? alternateIDs[slot-100] : slot
    }
    static func card(roll: Int, alternate: Bool = false) -> Int {
        if alternate, let index = alternateIDs.firstIndex(of:roll) { return 100 + index }
        return roll
    }
    static let packs = ["Knight Courier", "Midnight Gambit", "Royal Revelry", "Courtyard Clash"]
    static let pools = [[1, 3, 5, 11, 14, 17, 19, 21, 23, 26, 28, 31, 35, 41, 44, 48, 56, 64, 66, 68, 70, 72, 74, 77, 79, 84, 87, 90, 99, 115, 117, 119, 121, 123, 125, 127, 129, 131, 133, 135, 137, 139], [2, 4, 6, 9, 13, 15, 18, 20, 22, 25, 27, 29, 32, 36, 42, 47, 51, 60, 65, 67, 69, 71, 73, 76, 78, 81, 86, 89, 98, 116, 118, 120, 122, 124, 126, 128, 130, 132, 134, 136, 138], [0, 10, 16, 30, 34, 38, 40, 45, 49, 52, 54, 57, 59, 62, 75, 82, 85, 91, 93, 95, 97, 141, 143, 145, 147, 149, 151, 153, 155, 157, 159, 161, 163], [7, 8, 12, 24, 33, 37, 39, 43, 46, 50, 53, 55, 58, 61, 63, 80, 83, 88, 92, 94, 96, 140, 142, 144, 146, 148, 150, 152, 154, 156, 158, 160, 162, 164]]
    static let titles = ["Mirror Match", "Coffee Gambit", "Pocket Queen", "Dark Square", "Bishop Signal", "Castle Post", "Time Trouble", "Check by Mail", "Queen’s Echo", "Chess Clock", "Lost Bishop", "Pawn Pitch", "Blitz Booth", "Queen’s Cut", "Rook Riddle", "Checkmate FM", "Counterplay", "Knight Vision", "Pawn Express", "Palace Tales", "Royal Premiere", "Grandmaster Class", "Crown Council", "Castle Library", "The Long Game", "Bishop Brunch", "Double Check", "King’s Bench", "Pawn Census", "Spectator Seats", "Quiet Move", "Knight Market", "Rook Route", "Pawn Parade", "King’s Court", "Fork Fight", "Knight Games", "Rank and File", "Checkered Path", "Pawn Shots", "Pawn Picnic", "Castle Garden", "Crown Jewels", "Knight Lights", "Pawn Sprout", "Castle Quest", "King’s Feast", "Checkmate Club", "Castle Builders", "Royal Archive"]
    static let challenges = ["Send a selfie recreating the face of the last emoji you used.", "Send a voice note doing your best impression of me ordering coffee. I rate it out of ten.", "Send a tiny portrait of me made from five keyboard symbols.", "Write a two-sentence horror story about your sock drawer. I reply with the sequel.", "Describe a movie in four emoji. I’ll send back my guess.", "Write a three-line postcard from a place you made up.", "We each have a minute to find something orange and send a photo.", "Send a photo of one tiny detail. I’ll guess the whole object.", "Send the sound of an everyday object. Let me guess what made it.", "Send a picture of our mornings at the same hour in our own time zones.", "Invent fake directions to the moon. Send them as a voice memo.", "Pick a random object near you. Pitch it to me as a startup in one voice note.", "On a call, tell a story one sentence at a time. End with a plot twist.", "Make a ten-second silent movie and let me dub the dialogue.", "Text me a riddle. If I solve it, I send the next one.", "Host a two-minute radio show over a call. I’ll be the surprise guest.", "Write three trivia questions about us and host a tiny quiz on a call.", "Trade three photos of the strangest things in our neighborhoods. Vote on a winner.", "Send me half a drawing. I’ll finish it and send you the result.", "Trade voice notes to make a bedtime story with a very silly ending.", "Make one-minute movies with the same title. Host a video premiere with snacks and reviews.", "Teach each other a skill on video in 20 minutes. End with a tiny graduation.", "Plan a video game night with a handmade invitation and a prize speech.", "Read the same short story this week. Hold a two-person book club call with snacks.", "Trade a photo a day for a week. Make a shared album with absurd captions.", "Make pancakes together in the shape of our initials.", "Walk together until we find two matching things. Take a victory photo.", "Find a park bench and invent the story of how it got there.", "Count dogs on a short walk. Closest guess picks dessert.", "Sit somewhere busy and invent kind backstories for three strangers.", "Take a five-minute silent walk and compare what we noticed.", "Visit a market and find the funniest-shaped fruit together.", "Take turns picking the next turn on a short neighborhood walk.", "Make a shadow animal together and photograph the result.", "Draw a tiny chalk maze together on a permitted sidewalk.", "Meet up and make faces on our plates using fruit.", "Learn a board or card game neither of us has played. Play best of three.", "Visit a library and pick a book for each other by cover alone.", "Find a mural together and recreate one of the poses.", "Take four timer photos in a row, each with a different emotion.", "Pack a picnic together and draw a treasure map to the spot.", "Go to a garden and sketch the same leaf from opposite sides.", "Build a tiny tabletop museum together and give each other a tour.", "Take an evening stroll together and photograph three colorful lights.", "Plant something small together. Name it and set a date to check on it.", "Spend a day as tourists in our own town. Map, snacks and one souvenir each.", "Cook a themed dinner together and make a hand-lettered menu.", "Host a game afternoon together and design a team flag.", "Spend an afternoon building something together: a birdhouse, a puzzle or a cake tower.", "Spend an afternoon making a scrapbook page about our best adventure."]
    static let flavors = ["The board flipped. So did my face.", "Opened with a latte. Blundered the oat milk.", "Royalty, now in travel size.", "Something moved on h8. It wasn’t a piece.", "Four symbols. One long diagonal of meaning.", "Greetings from a square that isn’t on the board.", "Sixty seconds left. No increment.", "The knight sent a close-up. It’s a hoof.", "She heard a clink and resigned on the spot.", "Your move. My morning.", "Took the long diagonal. Ended up in orbit.", "Seeking funding. Will promote.", "One sentence a move. No takebacks.", "The director’s cut runs exactly ten seconds.", "What moves straight and never answers? Me.", "All rooks, all the time.", "Know your opponent. Then quiz them.", "Seen within an L-shaped radius.", "Half the pieces. Twice the drama.", "Once upon a time, the king castled into bed.", "Red carpet. Two seats. Zero critics.", "Lesson one: the student sets up the board.", "The council voted. Snacks passed unanimously.", "Quiet in the tower. We’re on chapter two.", "Seven days. Seven moves. One album.", "Flipped on the diagonal. Served on the square.", "Two of a kind. Both of us saw it.", "Reserved for royalty and pigeons.", "Counted every dog. Lost count at the corgi.", "Front-row seats. Everyone’s a grandmaster here.", "No talking. The board can hear you.", "The produce aisle has been forked.", "Left, right or straight. Mostly straight.", "The shadow pawn promoted to rabbit.", "Chalk lines only. Permission granted.", "Two forks. One plate. A masterpiece.", "New board. New rules. Same rivalry.", "Judged entirely by the cover. As intended.", "Strike a pose. Hold it for forty moves.", "Four frames. Four very different pawns.", "X marks the square. Bring napkins.", "Same leaf. Opposite colors.", "Admission is free. The gift shop is a drawer.", "The board looks better lit.", "Started on rank two. Growing toward eight.", "Tourists in our own kingdom.", "Menu in calligraphy. Dessert in ink.", "Our flag. Our rules. Our trophy.", "One afternoon. One very tall project.", "Every great game deserves a record."]
    static let topics = ["Make plans", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Make plans", "Favors", "Mischief", "Favors", "Mischief", "Mischief", "Mischief", "Mischief", "Counters", "Make plans", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Favors", "Favors", "Mischief", "Favors", "Favors", "Mischief", "Favors", "Mischief", "Mischief", "Favors", "Favors", "Favors", "Mischief", "Favors", "Favors", "Favors", "Favors", "Mischief", "Favors", "Make plans", "Favors", "Make plans", "Make plans", "Counters", "Mischief", "Make plans", "Make plans", "Counters", "Make plans", "Make plans", "Favors", "Make plans", "Favors", "Make plans", "Make plans", "Make plans", "Favors", "Make plans", "Make plans", "Make plans", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Favors", "Long distance", "Counters", "Counters", "Long distance", "Make plans", "Long distance", "Make plans", "Make plans", "Counters", "Make plans", "Counters", "Long distance", "Counters", "Counters", "Counters", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans"]
    static let descriptions = [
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
    static let finishes = ["Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Ghost", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Ultimate", "Prism", "Starlight", "Sunburst", "Ghost", "Ultimate", "Prism", "Starlight", "Sunburst", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver"] + ["Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver", "Prism", "Prism", "Prism", "Prism", "Prism", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver", "Prism", "Prism", "Prism", "Prism", "Prism"]
    enum Mode: String { case remote = "REMOTE", inPerson = "IN PERSON", either = "EITHER" }
    // Matches the mode printed on each original card. Expansion cards 101-125 are remote, 126-150 in person.
    private static let printedModes = Array("PREEEEEPPEPREEEEPEREEEERPEEEEEPERPPEEPPEPEEPEPPEEPPEPEEPREEPEPEPRRRRRRRRRRRPREERPRPPEEEREEEPPPPPPEEE")
    static func mode(_ id: Int) -> Mode {
        let i = base(id)
        if i >= 115 { return i < 140 ? .remote : .inPerson }
        switch printedModes[i] { case "R": return .remote; case "P": return .inPerson; default: return .either }
    }
    // The first two packs are played remotely, the last two in person.
    static func packFits(_ pack: Int, _ id: Int) -> Bool { mode(id) != (pack < 2 ? .inPerson : .remote) }
    static func topic(_ id: Int) -> String {
        id >= 115 ? (id < 140 ? "Long distance" : "Make plans") : topics[base(id)]
    }
    static func title(_ id: Int) -> String {
        id >= 115 ? titles[id - 115] : String(descriptions[id].prefix { $0 != "." })
    }
    static func caption(_ id: Int) -> String {
        guard id >= 115 else { return descriptions[id] }
        let k = id - 115
        return titles[k] + ". " + flavors[k] + " " + challenges[k]
    }
    static func tier(_ i:Int) -> Int {
        if i >= 115 { let k = (i-115)%25; return k < 15 ? 0 : k < 20 ? 1 : 2 }
        return i == 7 || i >= 91 ? 2 : ((4...6).contains(i) || i >= 64 ? 1 : 0)
    }
    static let choices = 4
    private var offersKey: String { key + ".offers" }
    /// Cards shown in a pack that is open but not yet kept. Saved, so leaving can't reroll them.
    var offers: [String:[Int]] { defaults.dictionary(forKey: offersKey) as? [String:[Int]] ?? [:] }

    /// Open a pack: four different cards, each rolled with the usual rarity and alternate-art odds.
    func offer(_ week: String, pack: Int) -> [Int]? {
        guard !chat.isEmpty, receipts[week] == -1 else { return nil }
        if let saved = offers[week], saved.count == Self.choices { return saved }
        guard Self.pools.indices.contains(pack) else { return nil }
        var picks: [Int] = []
        var attempts = 0
        while picks.count < Self.choices && attempts < 400 {
            attempts += 1
            let roll = Int.random(in:0..<10)
            let tier = roll < 6 ? 0 : roll < 9 ? 1 : 2
            let open = Self.pools[pack].filter { Self.tier($0) == tier && !picks.map(Self.base).contains($0) }
            guard let baseID = open.randomElement() else { continue }
            picks.append(Self.card(roll:baseID, alternate:Int.random(in:0..<5) == 0))
        }
        guard picks.count == Self.choices else { return nil }
        var saved = offers
        saved[week] = picks
        defaults.set(saved, forKey:offersKey)
        return picks
    }

    /// Keep one of the offered cards. The other three are gone.
    @discardableResult
    func choose(_ week: String, _ id: Int) -> Bool {
        var saved = receipts
        guard saved[week] == -1, let picks = offers[week], picks.contains(id) else { return false }
        saved[week] = id
        defaults.set(saved, forKey:key)
        var pending = offers
        pending[week] = nil
        defaults.set(pending, forKey:offersKey)
        return true
    }

    /// Open a pack and keep its first card. Used by tests and old call sites.
    func pull(_ week: String, pack:Int = 0) -> Int? {
        guard let picks = offer(week, pack:pack), choose(week, picks[0]) else { return nil }
        return picks[0]
    }

    /// Version 1.8 reopens every pack once: wins stay banked, but each opened pack goes back to
    /// sealed, so it can be opened again with the pick-one-of-four flow. Played marks reset too.
    static let reopenMarker = "weekly.prizes.reopened.1"
    static func reopenPacksOnce(_ defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey:reopenMarker) else { return }
        for (name, value) in defaults.dictionaryRepresentation() where name.hasPrefix("weekly.prizes.1.") {
            if name.hasSuffix(".played") || name.hasSuffix(".offers") {
                defaults.removeObject(forKey:name)
            } else if let receipts = value as? [String:Int] {
                defaults.set(receipts.mapValues { _ in -1 }, forKey:name)
            }
        }
        defaults.set(true, forKey:reopenMarker)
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

// Expansion cards are drawn on frames cut from the original art (Tools/card_frames.py):
// the same border, title bar, label strip and foil, with a scene window from an original card.
@MainActor private var cardCache: [Int:UIImage] = [:]

@MainActor func cardImage(_ id:Int) -> UIImage {
    if id < 115 { return UIImage(named:"Prize\(id)") ?? UIImage() }
    if let cached = cardCache[id] { return cached }
    let image = expansionCard(id)
    cardCache[id] = image
    return image
}

private func expansionCard(_ id:Int) -> UIImage {
    let k = id-115
    let tier = WeeklyPrizes.tier(id)
    let size = CGSize(width:380,height:528)
    let ink = UIColor(red:0.153,green:0.125,blue:0.212,alpha:1)
    let paper = UIColor(red:1,green:0.96,blue:0.85,alpha:1)
    let scene = [1, 62, 31, 22, 41, 56, 54, 70, 19, 65, 12, 14, 20, 13, 27, 87, 4, 73, 36, 23, 94, 84, 97, 18, 99, 49, 50, 44, 8, 60, 16, 55, 10, 17, 58, 38, 86, 28, 26, 2, 0, 74, 39, 57, 25, 95, 91, 96, 82, 98][k]
    func gradient(_ colors:[UIColor],_ rect:CGRect,horizontal:Bool) -> UIColor {
        let image = UIGraphicsImageRenderer(size:rect.size).image { context in
            let space = CGColorSpaceCreateDeviceRGB()
            let g = CGGradient(colorsSpace:space,colors:colors.map(\.cgColor) as CFArray,locations:nil)!
            context.cgContext.drawLinearGradient(g,start:.zero,end:horizontal ? CGPoint(x:rect.width,y:0) : CGPoint(x:0,y:rect.height),options:[])
        }
        return UIColor(patternImage:image)
    }
    func text(_ string:String,_ rect:CGRect,_ font:UIFont,_ color:UIColor,align:NSTextAlignment = .center,kern:CGFloat = 0,center:Bool = true) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = align
        paragraph.lineBreakMode = .byWordWrapping
        let attributes:[NSAttributedString.Key:Any] = [.font:font,.foregroundColor:color,.paragraphStyle:paragraph,.kern:kern]
        let value = NSAttributedString(string:string,attributes:attributes)
        let bounds = value.boundingRect(with:CGSize(width:rect.width,height:.greatestFiniteMagnitude),options:[.usesLineFragmentOrigin],context:nil)
        let y = center ? rect.midY - ceil(bounds.height)/2 : rect.minY
        value.draw(with:CGRect(x:rect.minX,y:y,width:rect.width,height:ceil(bounds.height)),options:[.usesLineFragmentOrigin],context:nil)
    }
    let format = UIGraphicsImageRendererFormat.default()
    format.scale = 2
    return UIGraphicsImageRenderer(size:size,format:format).image { context in
        if let art = UIImage(named:"Prize\(scene)")?.cgImage, art.width == 760,
           let window = art.cropping(to:CGRect(x:56,y:168,width:648,height:394)) {
            UIImage(cgImage:window).draw(in:CGRect(x:28,y:84,width:324,height:197))
        }
        UIImage(named:"CardFrame\(tier)")?.draw(in:CGRect(origin:.zero,size:size))
        let title = WeeklyPrizes.titles[k]
        var titleFont = UIFont.systemFont(ofSize:27,weight:.bold)
        while (title as NSString).size(withAttributes:[.font:titleFont]).width > 296 && titleFont.pointSize > 18 {
            titleFont = titleFont.withSize(titleFont.pointSize-1)
        }
        let titleRect = CGRect(x:40,y:24,width:300,height:48)
        let titleColor = [paper,
                          gradient([UIColor(red:0.93,green:0.97,blue:1,alpha:1),UIColor(red:0.66,green:0.76,blue:0.88,alpha:1)],CGRect(x:0,y:0,width:380,height:72),horizontal:false),
                          gradient([UIColor(red:1,green:0.72,blue:0.92,alpha:1),UIColor(red:0.80,green:0.70,blue:1,alpha:1),UIColor(red:1,green:0.93,blue:0.70,alpha:1)],CGRect(x:0,y:0,width:380,height:72),horizontal:true)][tier]
        text(title,titleRect,titleFont,titleColor)
        let mode = WeeklyPrizes.mode(id).rawValue
        text(["COMMON","RARE","LEGENDARY"][tier],CGRect(x:33,y:299,width:160,height:20),.systemFont(ofSize:12.5,weight:.bold),ink,align:.left,kern:1.7)
        text("\(mode) / \(k+101)",CGRect(x:150,y:299,width:153,height:20),.systemFont(ofSize:10.5,weight:.bold),ink,align:.right,kern:1.3)
        text(WeeklyPrizes.flavors[k],CGRect(x:34,y:326,width:312,height:48),.systemFont(ofSize:14.5),ink)
        text(WeeklyPrizes.challenges[k],CGRect(x:36,y:378,width:308,height:tier == 2 ? 72 : 80),.systemFont(ofSize:16.5,weight:.bold),ink)
        if tier < 2 {
            text("GAMBIT / 02",CGRect(x:90,y:477,width:200,height:18),.systemFont(ofSize:11,weight:.bold),ink,kern:2.6)
        }
    }
}

private struct PrizeDisplay: View {
    let id: Int
    let finish: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        if let url = prizeMovie(id) {
            if reduce {
                Image(uiImage:cardImage(id)).resizable().scaledToFit()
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
        Image(uiImage:cardImage(id)).resizable().scaledToFit()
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
    let pack: Int
    let count: Int
    let saved: [Int]?
    let open: () -> [Int]?
    let keep: (Int) -> Bool
    let finish: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var offer: [Int]?
    @State private var focus = 0
    @State private var torn = false
    @State private var revealed = false
    @State private var arrived = false
    @State private var kept = false

    private var wrapper: some View {
        Image("Pack\(pack)").resizable().scaledToFit().frame(width:144,height:232)
    }
    private func tierName(_ id: Int) -> String { ["Common","Rare","Legendary"][WeeklyPrizes.tier(WeeklyPrizes.base(id))] }

    var body: some View {
        VStack(spacing:10) {
            Label(WeeklyPrizes.packs[pack],systemImage:"crown.fill").font(.headline)
            if let offer, revealed {
                choices(offer)
            } else {
                Button {
                    guard offer == nil, let ids = open() else { return }
                    offer = ids
                } label: {
                    ZStack {
                        ForEach(0..<12,id: \.self) { index in
                            Image(systemName:"sparkle")
                                .foregroundStyle(index.isMultiple(of:2) ? Color.yellow : Color.mint)
                                .offset(y:torn ? -124 : -52)
                                .rotationEffect(.degrees(Double(index)*30))
                                .opacity(torn ? 0 : (offer == nil ? 0 : 1))
                                .animation(reduce ? nil : .easeOut(duration:0.58),value:torn)
                        }
                        wrapper.mask(alignment:.top) { Rectangle().frame(height:30) }
                            .offset(x:torn ? 55 : 0,y:torn ? -48 : 0)
                            .rotationEffect(.degrees(torn ? 16 : 0))
                            .opacity(torn ? 0 : 1)
                        wrapper.mask(alignment:.bottom) { Rectangle().frame(height:202) }
                            .offset(y:torn ? 176 : 0)
                            .opacity(torn ? 0 : 1)
                    }
                    .frame(maxWidth:.infinity).frame(height:236).clipped()
                    .scaleEffect(arrived || reduce ? 1 : 0.65)
                    .rotationEffect(.degrees(arrived || reduce ? 0 : -9))
                }.buttonStyle(.plain).disabled(offer != nil)
                Text(offer == nil ? "Tap to open · Pick 1 of 4 · \(count) ready" : "Opening…").font(.subheadline.bold())
            }
        }
        .padding(12).background(Color.black.opacity(0.2),in:RoundedRectangle(cornerRadius:18))
        .onAppear {
            if let saved { offer = saved; torn = true; revealed = true }
            withAnimation(reduce ? nil : .spring(duration:0.5,bounce:0.35)) { arrived = true }
        }
        .sensoryFeedback(.impact(weight:.light),trigger:torn)
        .sensoryFeedback(.selection,trigger:focus)
        .sensoryFeedback(.success,trigger:kept)
        .task(id:offer) {
            guard offer != nil, !revealed else { return }
            if !reduce {
                withAnimation(.easeOut(duration:0.25)) { torn = true }
                try? await Task.sleep(for:.milliseconds(260))
                guard !Task.isCancelled else { return }
            } else { torn = true }
            withAnimation(reduce ? nil : .spring(duration:0.5,bounce:0.24)) { revealed = true }
        }
    }

    // Four cards fan in face up. Tap one to look closer, then keep it.
    private func choices(_ ids: [Int]) -> some View {
        let chosen = ids[min(focus,ids.count-1)]
        return VStack(spacing:12) {
            Text("Pick one to keep").font(.subheadline.bold())
            Image(uiImage:cardImage(chosen)).resizable().scaledToFit().frame(maxWidth:250)
                .shadow(color:.yellow.opacity(WeeklyPrizes.tier(WeeklyPrizes.base(chosen)) == 2 ? 0.55 : 0.2),radius:10)
                .id(chosen).transition(.scale(scale:0.9).combined(with:.opacity))
                .accessibilityLabel(WeeklyPrizes.caption(chosen))
            HStack(spacing:8) {
                ForEach(Array(ids.enumerated()),id:\.offset) { index, id in
                    Button { withAnimation(reduce ? nil : .spring(duration:0.3)) { focus = index } } label: {
                        VStack(spacing:4) {
                            Image(uiImage:cardImage(id)).resizable().scaledToFit()
                                .overlay(RoundedRectangle(cornerRadius:6).stroke(focus == index ? lime : .clear,lineWidth:3))
                                .scaleEffect(focus == index ? 1.06 : 1)
                            Text(tierName(id)).font(.caption2.bold()).foregroundStyle(focus == index ? lime : .white.opacity(0.7))
                        }
                    }.buttonStyle(.plain)
                    .rotation3DEffect(.degrees(revealed || reduce ? 0 : 90),axis:(x:0,y:1,z:0))
                    .animation(reduce ? nil : .spring(duration:0.45,bounce:0.2).delay(Double(index)*0.08),value:revealed)
                    .accessibilityLabel("\(tierName(id)): \(WeeklyPrizes.caption(id))")
                }
            }
            Button {
                guard !kept, keep(chosen) else { return }
                kept = true
                finish(chosen)
            } label: { Text("Keep \(WeeklyPrizes.title(chosen))").lineLimit(1).minimumScaleFactor(0.7) }
                .buttonStyle(Action())
            Text("The other three go back in the pack.").font(.caption).foregroundStyle(.white.opacity(0.7))
        }
    }
}

struct WinnerShelf: View {
    let chat: String
    let send: (Int) -> Void
    @State private var receipts: [String:Int] = [:]
    @State private var expanded: Bool
    @State private var selected: Int?
    init(chat: String, expanded: Bool = false, selected: Int? = nil, send: @escaping (Int) -> Void) {
        self.chat = chat
        self.send = send
        _expanded = State(initialValue:expanded)
        _selected = State(initialValue:selected)
    }
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var played: [String:Int] = [:]
    @State private var pack = 0
    @State private var showAll = false
    private func caption(_ id:Int) -> String { WeeklyPrizes.caption(id) }
    private func pendingPack(_ ids: [Int]?) -> Int? {
        guard let id = ids?.first else { return nil }
        return WeeklyPrizes.pools.firstIndex { $0.contains(WeeklyPrizes.base(id)) }
    }
    private var slots: [Int] {
        (Array(0..<100) + Array(115..<165)).flatMap { i -> [Int] in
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
                    Image("Pack2").resizable().scaledToFit().frame(width:36,height:46).clipShape(RoundedRectangle(cornerRadius:5)).rotationEffect(.degrees(-7))
                    Text("Card collection").font(.headline)
                    Spacer()
                    Text("\(total) / 150").monospacedDigit()
                    Image(systemName:expanded ? "chevron.up" : "chevron.down")
                }.padding(14).background(tint,in:RoundedRectangle(cornerRadius:16)).foregroundStyle(ink)
            }.buttonStyle(.plain)
            if let next = packs.first {
                let pending = book.offers[next]
                if pending == nil {
                    Text("You won a pack. Choose one to open.").font(.subheadline.bold())
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:10),count:2),spacing:10) {
                        ForEach(0..<4,id:\.self) { choice in
                            Button { withAnimation(reduce ? nil : .spring(duration:0.3)) { pack = choice } } label: {
                                HStack(spacing:8) {
                                    Image("Pack\(choice)").resizable().scaledToFit().frame(width:30,height:48)
                                    VStack(alignment:.leading,spacing:2) {
                                        Text(WeeklyPrizes.packs[choice]).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.75)
                                        Text(choice < 2 ? "Remote" : "In person").font(.caption)
                                    }
                                    Spacer(minLength:0)
                                }.padding(8).frame(maxWidth:.infinity)
                                .background(pack == choice ? tint : Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:12))
                                .foregroundStyle(pack == choice ? ink : Color.white)
                            }.buttonStyle(.plain)
                            .accessibilityAddTraits(pack == choice ? .isSelected : [])
                        }
                    }
                }
                VictoryPack(pack:pendingPack(pending) ?? pack,count:packs.count,saved:pending,
                            open:{ book.offer(next,pack:pack) },keep:{ book.choose(next,$0) }) { id in
                    receipts = book.receipts
                    expanded = true
                    selected = id
                }.id("\(next)-\(pending == nil ? pack : -1)")
                Text("Remote packs hold cards you can play apart. In-person packs are for meeting up.")
                    .font(.caption).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.75))
            } else if expanded {
                Text("Lead on points when Friday ends (Central time) to earn a card pack. Ties earn none.")
                    .font(.subheadline).multilineTextAlignment(.center)
            }
            if expanded {
                Text("Each card in a pack: Common 60% · Rare 30% · Legendary 10%. 15 cards can show alternate art.")
                    .font(.caption).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.75))
                if let id = selected {
                    Text(WeeklyPrizes.finishes[id] + ((100..<115).contains(id) ? " · Alternate art" : "") + (prizeMovie(id) == nil ? " · Drag to tilt" : (reduce ? "" : " · Animated"))).font(.caption.bold())
                    PrizeDisplay(id:id,finish:WeeklyPrizes.finishes[id]).frame(maxWidth:310)
                        .accessibilityLabel(caption(id)).id(id)
                        .transition(.scale(scale:0.65).combined(with:.opacity))
                    let topic = WeeklyPrizes.topic(id)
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
                HStack {
                    Text(showAll ? "All 150 cards" : "Your cards").font(.headline)
                    Spacer()
                    Button(showAll ? "Show mine" : "Show all 150") { showAll.toggle() }.font(.subheadline.bold())
                }
                if !showAll && total == 0 {
                    Text("No cards yet. Win a week to earn your first pack.").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                }
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:4),spacing:10) {
                    ForEach(showAll ? slots : slots.filter { count($0) > 0 },id:\.self) { i in
                        let copies = count(i)
                        Button { selected = i } label: {
                            VStack(spacing:3) {
                                if copies > 0 {
                                    Image(uiImage:cardImage(i)).resizable().scaledToFit()
                                        .opacity(played[String(i), default: 0] >= copies ? 0.45 : 1)
                                } else {
                                    RoundedRectangle(cornerRadius:8).fill(ink).aspectRatio(380.0/528,contentMode:.fit)
                                        .overlay(Image(systemName:"lock.fill").foregroundStyle(tint))
                                }
                                Text(String(format:"%03d",WeeklyPrizes.base(i)+1 - (i >= 115 ? 15 : 0)) + ((100..<115).contains(i) ? "★" : "") + (copies > 1 ? " ×\(copies)" : "")).font(.caption.monospacedDigit())
                            }
                        }.disabled(copies == 0).buttonStyle(.plain)
                        .accessibilityLabel(copies == 0 ? "Card \(i+1), locked" : caption(i) + ", \(copies) copies")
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
    guard let data = cardImage(id).pngData() else { return }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("prize-\(id).png")
    do {
        try data.write(to:url,options:.atomic)
        conversation.insertAttachment(url, withAlternateFilename:"Weekly-prize.png", completionHandler:nil)
    } catch { return }
}
#endif
