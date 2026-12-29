import Foundation

struct Position {
    struct Man: Identifiable {
        let id: Int
        var kind: Character
        var square: Int
    }
    var men: [Man]
    init(_ board: String) {
        men = board.enumerated().compactMap { i, piece in
            piece == "." ? nil : Man(id: i, kind: piece, square: i)
        }
    }
    static func name(_ i: Int) -> String {
        String(UnicodeScalar(97 + i % 8)!) + String(i / 8 + 1)
    }
    static func square(_ name: Substring) -> Int {
        Int(name.utf8.first!) - 97 + 8 * (Int(name.utf8.last!) - 49)
    }
    static func display(_ i: Int, white: Bool) -> Int {
        i ^ (white ? 56 : 7)
    }
    func piece(_ square: Int) -> Character? { men.first { $0.square == square }?.kind }

    // Keep identities stable across moves so SwiftUI can slide both castling pieces.
    mutating func apply(_ move: String) {
        let from = Self.square(move.prefix(2))
        let to = Self.square(move.dropFirst(2).prefix(2))
        guard let kind = piece(from) else { return }
        if kind.lowercased() == "p", from % 8 != to % 8, piece(to) == nil {
            men.removeAll { $0.square == from / 8 * 8 + to % 8 }
        }
        if kind.lowercased() == "k", abs(to - from) == 2 {
            let rook = from + (to > from ? 3 : -4)
            if let i = men.firstIndex(where: { $0.square == rook }) {
                men[i].square = (from + to) / 2
            }
        }
        men.removeAll { $0.square == to }
        if let i = men.firstIndex(where: { $0.square == from }) {
            men[i].square = to
            if move.count == 5 {
                men[i].kind = Character(kind.isUppercase ? move.suffix(1).uppercased() : String(move.suffix(1)))
            }
        }
    }
}
