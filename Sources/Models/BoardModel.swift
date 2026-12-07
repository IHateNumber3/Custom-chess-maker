import SwiftUI

@MainActor
final class BoardModel: ObservableObject {
    @Published var squares: [BoardPiece?] = Array(repeating: nil, count: 64)
    @Published var selectedSquare: Int?
    @Published var selectedPiece: PieceDefinition = PieceDefinition.examples[0]
    @Published var spawnSide: PieceSide = .white
    @Published var spawnMode = false

    init() {
        resetBoard()
    }

    func resetBoard() {
        squares = Array(repeating: nil, count: 64)
        let pawn = PieceDefinition(name: "Pawn", symbol: "♟", movementKind: .step,
                                   vectors: [MovementVector(file: 0, rank: 1)])
        let rook = PieceDefinition(name: "Rook", symbol: "♜", movementKind: .slide,
                                   vectors: [MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                                             MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1)])
        let knight = PieceDefinition(name: "Knight", symbol: "♞", movementKind: .jump,
                                     vectors: [MovementVector(file: 2, rank: 1), MovementVector(file: 1, rank: 2),
                                               MovementVector(file: -1, rank: 2), MovementVector(file: -2, rank: 1),
                                               MovementVector(file: -2, rank: -1), MovementVector(file: -1, rank: -2),
                                               MovementVector(file: 1, rank: -2), MovementVector(file: 2, rank: -1)])
        let bishop = PieceDefinition(name: "Bishop", symbol: "♝", movementKind: .slide,
                                     vectors: [MovementVector(file: 1, rank: 1), MovementVector(file: -1, rank: 1),
                                               MovementVector(file: 1, rank: -1), MovementVector(file: -1, rank: -1)])
        let queen = PieceDefinition(name: "Queen", symbol: "♛", movementKind: .slide,
                                    vectors: rook.vectors + bishop.vectors)
        let king = PieceDefinition(name: "King", symbol: "♚", movementKind: .step,
                                   vectors: rook.vectors + bishop.vectors)
        let back = [rook, knight, bishop, queen, king, bishop, knight, rook]
        for file in 0..<8 {
            squares[file] = BoardPiece(definition: back[file], side: .black)
            squares[8 + file] = BoardPiece(definition: pawn, side: .black)
            squares[48 + file] = BoardPiece(definition: pawn, side: .white)
            squares[56 + file] = BoardPiece(definition: back[file], side: .white)
        }
        selectedSquare = nil
    }

    func tapSquare(_ index: Int) {
        guard squares.indices.contains(index) else { return }
        if spawnMode {
            squares[index] = BoardPiece(definition: selectedPiece, side: spawnSide)
            return
        }
        if let selectedSquare {
            if selectedSquare == index {
                self.selectedSquare = nil
            } else if let piece = squares[selectedSquare] {
                squares[index] = piece
                squares[selectedSquare] = nil
                self.selectedSquare = nil
            } else {
                self.selectedSquare = index
            }
        } else if squares[index] != nil {
            selectedSquare = index
        }
    }
}
