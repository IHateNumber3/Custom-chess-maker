import SwiftUI

@MainActor
final class BoardModel: ObservableObject {
    @Published var boardWidth = 8
    @Published var boardHeight = 8
    @Published var squares: [BoardPiece?] = Array(repeating: nil, count: 64)
    @Published var selectedSquare: Int?
    @Published var currentTurn: PieceSide = .white
    @Published var legalTargets: Set<Int> = []
    @Published var selectedPiece: PieceDefinition = PieceDefinition.examples[0]
    @Published var pieceLibrary: [PieceDefinition] = PieceDefinition.examples
    @Published var savedBoards: [BoardPreset] = []
    @Published var spawnSide: PieceSide = .white
    @Published var spawnMode = false

    private let libraryKey = "customChess.pieceLibrary.v1"
    private let boardsKey = "customChess.boardPresets.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: libraryKey),
           let saved = try? JSONDecoder().decode([PieceDefinition].self, from: data),
           !saved.isEmpty {
            pieceLibrary = saved
        }
        if let data = UserDefaults.standard.data(forKey: boardsKey),
           let saved = try? JSONDecoder().decode([BoardPreset].self, from: data) {
            savedBoards = saved
        }
        resetBoard()
    }

    func savePiece(_ definition: PieceDefinition) {
        if let index = pieceLibrary.firstIndex(where: { $0.id == definition.id }) {
            pieceLibrary[index] = definition
        } else {
            pieceLibrary.append(definition)
        }
        selectedPiece = definition
        if let data = try? JSONEncoder().encode(pieceLibrary) {
            UserDefaults.standard.set(data, forKey: libraryKey)
        }
    }

    func removePiece(_ definition: PieceDefinition) {
        pieceLibrary.removeAll { $0.id == definition.id }
        if pieceLibrary.isEmpty { pieceLibrary = PieceDefinition.examples }
        if selectedPiece.id == definition.id { selectedPiece = pieceLibrary[0] }
        if let data = try? JSONEncoder().encode(pieceLibrary) {
            UserDefaults.standard.set(data, forKey: libraryKey)
        }
    }


    func saveCurrentBoard(named name: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let preset = BoardPreset(name: cleanName, width: boardWidth,
                                 height: boardHeight, squares: squares)
        savedBoards.append(preset)
        persistBoards()
    }

    func loadBoard(_ preset: BoardPreset) {
        currentTurn = .white
        boardWidth = preset.width
        boardHeight = preset.height
        squares = preset.squares
        if squares.count != boardWidth * boardHeight {
            squares = Array(repeating: nil, count: boardWidth * boardHeight)
        }
        clearSelection()
        spawnMode = false
    }

    func deleteBoard(_ preset: BoardPreset) {
        savedBoards.removeAll { $0.id == preset.id }
        persistBoards()
    }

    private func persistBoards() {
        if let data = try? JSONEncoder().encode(savedBoards) {
            UserDefaults.standard.set(data, forKey: boardsKey)
        }
    }

    func setBoardSize(width: Int, height: Int) {
        guard (6...12).contains(width), (6...12).contains(height) else { return }
        boardWidth = width
        boardHeight = height
        currentTurn = .white
        squares = Array(repeating: nil, count: width * height)
        clearSelection()
        if width == 8 && height == 8 { resetBoard() }
    }

    func resetBoard() {
        currentTurn = .white
        squares = Array(repeating: nil, count: boardWidth * boardHeight)
        guard boardWidth == 8 && boardHeight == 8 else {
            clearSelection()
            return
        }
        let pawn = PieceDefinition(name: "Pawn", symbol: "♟", movementKind: .step,
                                   vectors: [MovementVector(file: 0, rank: -1)],
                                   captureVectors: [MovementVector(file: -1, rank: -1),
                                                    MovementVector(file: 1, rank: -1)],
                                   mirrorsForBlack: true)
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
        clearSelection()
    }

    func clearBoard() {
        currentTurn = .white
        squares = Array(repeating: nil, count: boardWidth * boardHeight)
        clearSelection()
    }

    func tapSquare(_ index: Int) {
        guard squares.indices.contains(index) else { return }
        if spawnMode {
            squares[index] = BoardPiece(definition: selectedPiece, side: spawnSide)
            return
        }

        if let origin = selectedSquare, let movingPiece = squares[origin] {
            if legalTargets.contains(index) {
                squares[index] = movingPiece
                squares[origin] = nil
                currentTurn = movingPiece.side == .white ? .black : .white
                clearSelection()
                return
            }
            if let tappedPiece = squares[index], tappedPiece.side == movingPiece.side {
                selectSquare(index)
            } else {
                clearSelection()
            }
            return
        }

        if let piece = squares[index], piece.side == currentTurn { selectSquare(index) }
    }

    private func selectSquare(_ index: Int) {
        selectedSquare = index
        legalTargets = Set(legalMoves(from: index))
    }

    private func clearSelection() {
        selectedSquare = nil
        legalTargets = []
    }

    private func legalMoves(from index: Int) -> [Int] {
        guard let piece = squares[index] else { return [] }
        let startFile = index % boardWidth
        let startRank = index / boardWidth
        var result: [Int] = []

        let definition = piece.definition
        let maxDistance = definition.movementKind == .slide ? max(boardWidth, boardHeight) : 1

        func directedRank(_ vector: MovementVector) -> Int {
            definition.mirrorsForBlack && piece.side == .black ? -vector.rank : vector.rank
        }

        if let captureVectors = definition.captureVectors {
            if definition.canMoveToEmpty {
                for vector in definition.vectors where vector.file != 0 || vector.rank != 0 {
                    for distance in 1...maxDistance {
                        let file = startFile + vector.file * distance
                        let rank = startRank + directedRank(vector) * distance
                        guard (0..<boardWidth).contains(file), (0..<boardHeight).contains(rank) else { break }
                        let target = rank * boardWidth + file
                        if squares[target] != nil { break }
                        result.append(target)
                    }
                }
            }

            if definition.canCapture {
                for vector in captureVectors where vector.file != 0 || vector.rank != 0 {
                    for distance in 1...maxDistance {
                        let file = startFile + vector.file * distance
                        let rank = startRank + directedRank(vector) * distance
                        guard (0..<boardWidth).contains(file), (0..<boardHeight).contains(rank) else { break }
                        let target = rank * boardWidth + file
                        if let occupant = squares[target] {
                            if occupant.side != piece.side { result.append(target) }
                            break
                        }
                        if definition.movementKind != .slide { break }
                    }
                }
            }
        } else {
            for vector in definition.vectors where vector.file != 0 || vector.rank != 0 {
                for distance in 1...maxDistance {
                    let file = startFile + vector.file * distance
                    let rank = startRank + directedRank(vector) * distance
                    guard (0..<boardWidth).contains(file), (0..<boardHeight).contains(rank) else { break }
                    let target = rank * boardWidth + file
                    if let occupant = squares[target] {
                        if occupant.side != piece.side && definition.canCapture { result.append(target) }
                        break
                    } else if definition.canMoveToEmpty {
                        result.append(target)
                    }
                }
            }
        }
        return result
    }
}
