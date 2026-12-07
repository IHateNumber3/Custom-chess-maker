import SwiftUI

enum PieceSide: String, CaseIterable, Identifiable, Codable {
    case white = "White"
    case black = "Black"

    var id: String { rawValue }
    var tint: Color { self == .white ? Color(red: 0.96, green: 0.95, blue: 0.91) : Color(red: 0.20, green: 0.22, blue: 0.25) }
}

enum MovementKind: String, CaseIterable, Identifiable, Codable {
    case step = "Step"
    case slide = "Slide"
    case jump = "Jump"

    var id: String { rawValue }
}

struct MovementVector: Identifiable, Codable, Hashable {
    var id = UUID()
    var file: Int
    var rank: Int
}

struct PieceDefinition: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var movementKind: MovementKind
    var vectors: [MovementVector]
    var canCapture: Bool = true
    var canMoveToEmpty: Bool = true

    static let examples: [PieceDefinition] = [
        PieceDefinition(name: "Leaper", symbol: "✦", movementKind: .jump,
                        vectors: [MovementVector(file: 2, rank: 1), MovementVector(file: 1, rank: 2),
                                  MovementVector(file: -1, rank: 2), MovementVector(file: -2, rank: 1),
                                  MovementVector(file: -2, rank: -1), MovementVector(file: -1, rank: -2),
                                  MovementVector(file: 1, rank: -2), MovementVector(file: 2, rank: -1)]),
        PieceDefinition(name: "Tower", symbol: "⬟", movementKind: .slide,
                        vectors: [MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                                  MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1)])
    ]
}

struct BoardPiece: Identifiable, Hashable {
    var id = UUID()
    var definition: PieceDefinition
    var side: PieceSide
}
