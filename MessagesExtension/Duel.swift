import Foundation

struct Tactic: Decodable {
    struct Step: Decodable {
        let board: String
        let legal, answers: [String]
        let last: String
    }
    let id: String
    let rating: Int
    let white: Bool
    let steps: [Step]
}

enum Schedule {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Chicago")!
        return c
    }()
    static let origin = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14))!
    static func day(_ date: Date = Date()) -> Int {
        calendar.dateComponents([.day], from: origin, to: calendar.startOfDay(for: date)).day!
    }
    // Preserve the launch week and its receipt IDs. Dec 21–25 is the
    // transition week. Starting Dec 26, each week runs Saturday–Friday.
    static func week(_ day: Int) -> Int { day < 7 ? 0 : (day + 2) / 7 }
    static func closingDay(_ week: Int) -> Int { week == 0 ? 6 : week * 7 + 4 }
    static let sets = try! JSONDecoder().decode([[Tactic]].self,
        from: Data(contentsOf: Bundle.main.url(forResource: "Tactics", withExtension: "json")!))
    static func puzzles(_ day: Int) -> [Tactic] { sets[day % sets.count] }
}

// Each player owns one immutable result per day. Older bubbles can fill gaps.
struct Record: Codable {
    var scores: [Int:Int] = [:]
    var attempts: [Int:[[String]]]? = nil
    // Milliseconds by puzzle. Zero marks an untimed legacy attempt.
    var times: [Int:[Int]]? = nil
    func url(today: Int) -> URL {
        let bytes = Data((max(0,today-899)...today).map { UInt8((scores[$0] ?? -1)+1) })
        let payload = bytes.base64EncodedString().replacingOccurrences(of: "/", with: "_")
        let replay = attempts?[today]?.map { $0.joined(separator:",") }.joined(separator:"|").replacingOccurrences(of:"|",with:"~") ?? ""
        // Include two weeks so a later bubble can recover missed results.
        let clock = (max(0,today-13)...today).compactMap { day -> String? in
            guard let row = times?[day], scores[day] != nil else { return nil }
            return ([today-day] + row).map { String($0) }.joined(separator:",")
        }.joined(separator:"~")
        var suffix = replay.isEmpty ? "" : "?moves=" + replay
        if !clock.isEmpty { suffix += (suffix.isEmpty ? "?" : "&") + "ms=" + clock }
        return URL(string:"https://gambit.invalid/v1/\(today)/\(payload)\(suffix)")!
    }
    mutating func receive(_ url: URL, today: Int, puzzles: (Int)->[Tactic] = Schedule.puzzles) {
        let parts = url.pathComponents
        guard url.host == "gambit.invalid", parts.count == 4, parts[1] == "v1",
              let end = Int(parts[2]), (0...today).contains(end),
              let data = Data(base64Encoded: parts[3].replacingOccurrences(of:"_",with:"/")),
              data.count == min(end+1,900), data.allSatisfy({$0 <= 8}) else { return }
        for (offset,value) in data.reversed().enumerated() where value > 0 && scores[end-offset] == nil {
            scores[end-offset] = Int(value)-1
        }
        let items = URLComponents(url:url,resolvingAgainstBaseURL:false)?.queryItems
        if let clock = items?.first(where:{$0.name == "ms"})?.value, clock.utf8.count <= 512 {
            for entry in clock.split(separator:"~") {
                let fields = entry.components(separatedBy:",")
                guard fields.count == 4, let offset = Int(fields[0]),
                      (0..<min(14,data.count)).contains(offset),
                      let mask = scores[end-offset], data[data.count-1-offset] == UInt8(mask+1),
                      times?[end-offset] == nil else { continue }
                let row = fields.dropFirst().compactMap { Int($0) }
                guard row.count == 3, row.allSatisfy({ (0...90_000_000).contains($0) }) else { continue }
                if times == nil { times = [:] }
                times?[end-offset] = row
            }
        }
        guard let mask = scores[end], data.last == UInt8(mask+1), attempts?[end] == nil,
              let value = items?.first(where:{$0.name == "moves"})?.value,
              value.utf8.count <= 512 else { return }
        let lines = value.components(separatedBy:"~").map { $0.components(separatedBy:",") }
        let set = puzzles(end)
        guard lines.count == 3, set.count == 3, lines.indices.allSatisfy({
            Attempt.valid(lines[$0],puzzle:set[$0],solved:mask & (1 << $0) != 0)
        }) else { return }
        if attempts == nil { attempts = [:] }
        attempts?[end] = lines
    }
}

struct Standing {
    var elo = [1000,1000]
    var wonWeeks: [String] { history.filter { $0.scores[0] > $0.scores[1] }.map { String($0.week) } }
    var titles = [0,0]
    var daily = [0,0]
    var baseline = 1000
    var points = [0,0]
    var history: [(week:Int, scores:[Int])] = []

    init(_ mine: Record, _ theirs: Record, today: Int, puzzles: (Int)->[Tactic] = Schedule.puzzles) {
        // A missing card contributes no points and never creates a duel.
        let week = Schedule.week(today)
        var totals: [Int:[Int]] = [:]
        for (player,record) in [mine,theirs].enumerated() {
            for (day,mask) in record.scores where day <= today {
                let opponent = player == 0 ? theirs : mine
                var earned = mask.nonzeroBitCount
                if let a = record.times?[day], let b = opponent.times?[day],
                   a.count == 3, b.count == 3 {
                    let shared = mask & (opponent.scores[day] ?? 0)
                    for i in 0..<3 where shared & (1 << i) != 0 {
                        // Equal or unavailable times preserve the original shared point.
                        if b[i] > 0 && a[i] > b[i] { earned -= 1 }
                    }
                }
                totals[Schedule.week(day),default:[0,0]][player] += earned
            }
        }
        points = totals.removeValue(forKey:week) ?? [0,0]
        for (number,scores) in totals.sorted(by:{ $0.key < $1.key }) {
            history.append((number,scores))
            if scores[0] != scores[1] { titles[scores[0] > scores[1] ? 0 : 1] += 1 }
        }

        // Keep the existing paired Elo and daily record independent of titles.
        let days = mine.scores.keys.filter { $0 <= today && theirs.scores[$0] != nil }.sorted()
        for day in days {
            let masks = [mine.scores[day]!,theirs.scores[day]!]
            for (index,puzzle) in puzzles(day).enumerated() {
                for player in 0...1 {
                    let expected = 1 / (1 + pow(10,Double(puzzle.rating-elo[player])/400))
                    let actual = masks[player] & (1 << index) == 0 ? 0.0 : 1.0
                    elo[player] += Int((32*(actual-expected)).rounded())
                }
            }
            if masks[0].nonzeroBitCount != masks[1].nonzeroBitCount {
                daily[masks[0].nonzeroBitCount > masks[1].nonzeroBitCount ? 0 : 1] += 1
            }
            if Schedule.week(day) < week && day == days.last(where: { Schedule.week($0) == Schedule.week(day) }) {
                baseline = elo.min()!
                elo = [baseline,baseline]
            }
        }
    }
}

struct Round: Codable {
    var day: Int
    var results: [Bool] = []
    var moves: [[String]]? = nil
    var step = 0
    var reviewing = false
    var started: Date?
    var times: [Int]?
    mutating func startClock(now: Date = Date()) {
        guard !reviewing, results.count < 3, started == nil, step == 0 else { return }
        started = now
    }
    var mask: Int { results.enumerated().reduce(0) { $0 | ($1.element ? 1 << $1.offset : 0) } }
    mutating func play(_ move: String, puzzle: Tactic, now: Date = Date()) {
        guard results.count < 3, !reviewing, puzzle.steps[step].legal.contains(move) else { return }
        if moves == nil && results.isEmpty && step == 0 { moves = [[],[],[]] }
        moves?[results.count].append(move)
        let right = puzzle.steps[step].answers.contains(move)
        if right && step+1 < puzzle.steps.count { step += 1; return }
        if let start = started {
            let elapsed = now.timeIntervalSince(start)
            if times == nil { times = [0,0,0] }
            if elapsed > 0 && elapsed <= 90_000 {
                times?[results.count] = max(1,Int((elapsed * 1000).rounded()))
            }
            started = nil
        }
        results.append(right)
        step = 0
        reviewing = true
    }
}

enum Attempt {
    // A line ends at the first miss or the last correct player move.
    static func valid(_ moves:[String], puzzle:Tactic, solved:Bool) -> Bool {
        guard !moves.isEmpty, moves.count <= puzzle.steps.count else { return false }
        for (i,move) in moves.enumerated() {
            let step = puzzle.steps[i]
            guard step.legal.contains(move) else { return false }
            if !step.answers.contains(move) { return !solved && i == moves.count - 1 }
        }
        return solved && moves.count == puzzle.steps.count
    }
}

// What a player may revisit. Today's puzzles, and the friend's moves for any day,
// stay hidden until the player has finished that day's own set.
enum Review {
    static func days(mine: Record, today: Int, bank: Int = Schedule.sets.count) -> [Int] {
        let finished = mine.scores[today] != nil
        return mine.scores.keys.filter { day in
            guard day >= 0, day <= today else { return false }
            if day == today { return true }
            // The bank repeats. An old day that shares today's puzzles waits until today is done.
            return finished || (today - day) % bank != 0
        }.sorted(by: >)
    }
    static func mine(_ record: Record, day: Int, index: Int) -> [String] {
        guard record.scores[day] != nil, let lines = record.attempts?[day], lines.indices.contains(index) else { return [] }
        return lines[index]
    }
    static func friend(_ friend: Record, mine: Record, day: Int, index: Int) -> [String] {
        guard mine.scores[day] != nil, friend.scores[day] != nil,
              let lines = friend.attempts?[day], lines.indices.contains(index) else { return [] }
        return lines[index]
    }
    static func solution(_ puzzle: Tactic, mine: Record, day: Int) -> [String] {
        mine.scores[day] == nil ? [] : puzzle.steps.map { $0.answers[0] }
    }
}
