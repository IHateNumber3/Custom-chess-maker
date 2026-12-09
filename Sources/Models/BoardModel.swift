import SwiftUI

struct PromotionRequest: Identifiable {
    let id = UUID()
    let square: Int
    let origin: Int
    let side: PieceSide
    let movingName: String
    let captureNote: String
    let options: [PieceDefinition]
}

@MainActor
final class BoardModel: ObservableObject {
    @Published var boardWidth = 8
    @Published var boardHeight = 8
    @Published var squares: [BoardPiece?] = Array(repeating: nil, count: 64)
    @Published var selectedSquare: Int?
    @Published var currentTurn: PieceSide = .white
    @Published var gameStatus = "White to move"
    @Published var capturedByWhite: [BoardPiece] = []
    @Published var capturedByBlack: [BoardPiece] = []
    @Published var canUndo = false
    @Published var moveLog: [String] = []
    @Published var legalTargets: Set<Int> = []
    @Published var selectedPiece: PieceDefinition = PieceDefinition.examples[0]
    @Published var pieceLibrary: [PieceDefinition] = PieceDefinition.examples
    @Published var savedBoards: [BoardPreset] = []
    @Published var spawnSide: PieceSide = .white
    @Published var spawnMode = false
    @Published var pendingPromotion: PromotionRequest?
    @Published var chainCaptureSquare: Int?
    @Published var specialAbilitySource: Int?
    @Published var specialAbilityTargets: Set<Int> = []
    private var chainOrigin: Int?
    private var chainMovingName: String?
    private var chainCaptureNote = ""

    static let standardSpawnPieces: [PieceDefinition] = {
        let orthogonal = [MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                          MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1)]
        let diagonal = [MovementVector(file: 1, rank: 1), MovementVector(file: -1, rank: 1),
                        MovementVector(file: 1, rank: -1), MovementVector(file: -1, rank: -1)]
        let pawn = PieceDefinition(name: "Pawn", symbol: "♟", movementKind: .step,
            vectors: [MovementVector(file: 0, rank: -1)],
            captureVectors: [MovementVector(file: -1, rank: -1), MovementVector(file: 1, rank: -1)],
            mirrorsForBlack: true, isStandardPawn: true)
        let rook = PieceDefinition(name: "Rook", symbol: "♜", movementKind: .slide, vectors: orthogonal)
        let knight = PieceDefinition(name: "Knight", symbol: "♞", movementKind: .jump,
            vectors: [MovementVector(file: 2, rank: 1), MovementVector(file: 1, rank: 2),
                      MovementVector(file: -1, rank: 2), MovementVector(file: -2, rank: 1),
                      MovementVector(file: -2, rank: -1), MovementVector(file: -1, rank: -2),
                      MovementVector(file: 1, rank: -2), MovementVector(file: 2, rank: -1)])
        let bishop = PieceDefinition(name: "Bishop", symbol: "♝", movementKind: .slide, vectors: diagonal)
        let queen = PieceDefinition(name: "Queen", symbol: "♛", movementKind: .slide, vectors: orthogonal + diagonal)
        let king = PieceDefinition(name: "King", symbol: "♚", movementKind: .step, vectors: orthogonal + diagonal, isRoyalTarget: true)
        return [pawn, rook, knight, bishop, queen, king]
    }()
    private let libraryKey = "customChess.pieceLibrary.v1"
    private let boardsKey = "customChess.boardPresets.v1"

    private struct TurnSnapshot {
        var squares: [BoardPiece?]
        var currentTurn: PieceSide
        var capturedByWhite: [BoardPiece]
        var capturedByBlack: [BoardPiece]
        var moveLog: [String]
        var chainCaptureSquare: Int?
        var chainOrigin: Int?
        var chainMovingName: String?
        var chainCaptureNote: String
    }
    private var history: [TurnSnapshot] = []

    private func saveSnapshot() {
        history.append(TurnSnapshot(squares: squares, currentTurn: currentTurn,
                                    capturedByWhite: capturedByWhite,
                                    capturedByBlack: capturedByBlack,
                                    moveLog: moveLog,
                                    chainCaptureSquare: chainCaptureSquare,
                                    chainOrigin: chainOrigin,
                                    chainMovingName: chainMovingName,
                                    chainCaptureNote: chainCaptureNote))
        canUndo = true
    }

    func undoMove() {
        guard let previous = history.popLast() else { return }
        squares = previous.squares
        currentTurn = previous.currentTurn
        capturedByWhite = previous.capturedByWhite
        capturedByBlack = previous.capturedByBlack
        moveLog = previous.moveLog
        canUndo = !history.isEmpty
        pendingPromotion = nil
        chainCaptureSquare = previous.chainCaptureSquare
        chainOrigin = previous.chainOrigin
        chainMovingName = previous.chainMovingName
        chainCaptureNote = previous.chainCaptureNote
        clearSelection()
        refreshGameStatus()
    }

    private func clearHistory() {
        pendingPromotion = nil
        chainCaptureSquare = nil
        chainOrigin = nil
        chainMovingName = nil
        chainCaptureNote = ""
        history.removeAll()
        canUndo = false
        capturedByWhite = []
        capturedByBlack = []
        moveLog = []
    }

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
        clearHistory()
        boardWidth = preset.width
        boardHeight = preset.height
        squares = preset.squares
        if squares.count != boardWidth * boardHeight {
            squares = Array(repeating: nil, count: boardWidth * boardHeight)
        }
        clearSelection()
        spawnMode = false
        refreshGameStatus()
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
        guard (4...20).contains(width), (4...20).contains(height) else { return }
        boardWidth = width
        boardHeight = height
        currentTurn = .white
        clearHistory()
        squares = Array(repeating: nil, count: width * height)
        clearSelection()
        if width == 8 && height == 8 { resetBoard() }
        else { refreshGameStatus() }
    }

    func resetBoard() {
        currentTurn = .white
        clearHistory()
        squares = Array(repeating: nil, count: boardWidth * boardHeight)
        guard boardWidth == 8 && boardHeight == 8 else {
            clearSelection()
            refreshGameStatus()
            return
        }
        let pawn = PieceDefinition(name: "Pawn", symbol: "♟", movementKind: .step,
                                   vectors: [MovementVector(file: 0, rank: -1)],
                                   captureVectors: [MovementVector(file: -1, rank: -1),
                                                    MovementVector(file: 1, rank: -1)],
                                   mirrorsForBlack: true, isStandardPawn: true)
        let rook = PieceDefinition(name: "Rook", symbol: "♜", movementKind: .slide,
                                   vectors: [MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                                             MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1)], canCastle: true)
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
                                   vectors: rook.vectors + bishop.vectors, isRoyalTarget: true, canCastle: true)
        let back = [rook, knight, bishop, queen, king, bishop, knight, rook]
        for file in 0..<8 {
            squares[file] = BoardPiece(definition: back[file], side: .black)
            squares[8 + file] = BoardPiece(definition: pawn, side: .black)
            squares[48 + file] = BoardPiece(definition: pawn, side: .white)
            squares[56 + file] = BoardPiece(definition: back[file], side: .white)
        }
        clearSelection()
        refreshGameStatus()
    }

    func clearBoard() {
        currentTurn = .white
        clearHistory()
        squares = Array(repeating: nil, count: boardWidth * boardHeight)
        clearSelection()
        refreshGameStatus()
    }

    func tapSquare(_ index: Int) {
        guard squares.indices.contains(index), pendingPromotion == nil else { return }
        if spawnMode {
            saveSnapshot()
            if squares[index] != nil {
                squares[index] = nil
            } else {
                squares[index] = BoardPiece(definition: selectedPiece, side: spawnSide)
            }
            clearSelection()
            refreshGameStatus()
            return
        }
        if gameStatus == "Stalemate" || gameStatus.hasPrefix("Checkmate") { return }

        if let source = specialAbilitySource {
            if specialAbilityTargets.contains(index) {
                performSpecialAbility(from: source, to: index)
                return
            }
            if index == source {
                specialAbilitySource = nil
                specialAbilityTargets = []
                if let piece = squares[source] { selectSquare(source) }
                return
            }
            specialAbilitySource = nil
            specialAbilityTargets = []
        }

        if let origin = selectedSquare, let movingPiece = squares[origin] {
            if index == origin,
               !movingPiece.definition.specialAttackBlocks.isEmpty,
               movingPiece.definition.specialAttackBlocks.contains(where: { $0.kind == .effect }) {
                activateSpecialAbility(at: origin)
                return
            }
            if chainCaptureSquare != nil && !legalTargets.contains(index) { return }
            if legalTargets.contains(index) {
                let jumpedIndex = checkerCaptureVictimIndex(from: origin, to: index, piece: movingPiece)
                let capturedIndex = jumpedIndex ?? (squares[index] == nil ? nil : index)
                let capturedPiece = capturedIndex.flatMap { squares[$0] }
                if chainCaptureSquare == nil { saveSnapshot() }
                if let capturedIndex { squares[capturedIndex] = nil }
                if let captured = capturedPiece {
                    if movingPiece.side == .white { capturedByWhite.append(captured) }
                    else { capturedByBlack.append(captured) }
                }
                var movedPiece = movingPiece
                // The special-move window exists only before this piece's first move.
                // Any first move consumes every configured opening option, including
                // when the player chooses an ordinary move instead.
                if !movingPiece.hasMoved && movingPiece.definition.firstSpecialMovesEnabled {
                    movedPiece.usedFirstSpecialMoveIDs.formUnion(
                        movingPiece.definition.firstSpecialMoves.map(\.id)
                    )
                }
                movedPiece.hasMoved = true
                squares[index] = movedPiece
                squares[origin] = nil

                var castleNotation = ""
                if movingPiece.definition.isRoyalTarget && movingPiece.definition.canCastle,
                   abs((index % boardWidth) - (origin % boardWidth)) == 2,
                   boardWidth == 8, boardHeight == 8 {
                    let rank = origin / boardWidth
                    let kingSide = index % boardWidth > origin % boardWidth
                    let rookOrigin = rank * boardWidth + (kingSide ? 7 : 0)
                    let rookDestination = rank * boardWidth + (kingSide ? 5 : 3)
                    if var rook = squares[rookOrigin], rook.definition.canCastle {
                        rook.hasMoved = true
                        squares[rookDestination] = rook
                        squares[rookOrigin] = nil
                    }
                    castleNotation = kingSide ? " O-O" : " O-O-O"
                }

                if jumpedIndex != nil, let capturedPiece, movingPiece.definition.allowsChainCapture {
                    if chainOrigin == nil {
                        chainOrigin = origin
                        chainMovingName = movingPiece.definition.name
                    }
                    chainCaptureNote += " × \(capturedPiece.definition.name)"
                    chainCaptureSquare = index
                    let nextCaptures = legalMoves(from: index)
                    if !nextCaptures.isEmpty {
                        selectedSquare = index
                        legalTargets = Set(nextCaptures)
                        return
                    }
                }

                let finalOrigin = chainOrigin ?? origin
                let finalMovingName = chainMovingName ?? movingPiece.definition.name
                let finalCaptureNote = chainCaptureNote + (chainOrigin == nil
                    ? (capturedPiece.map { " × \($0.definition.name)" } ?? "") + castleNotation
                    : "")
                chainCaptureSquare = nil
                chainOrigin = nil
                chainMovingName = nil
                chainCaptureNote = ""

                let destinationRank = index / boardWidth
                let reachedPromotionRank =
                    (movingPiece.side == .white && destinationRank == 0) ||
                    (movingPiece.side == .black && destinationRank == boardHeight - 1)
                let options = reachedPromotionRank ? promotionOptions(for: movingPiece.definition) : []
                if !options.isEmpty {
                    pendingPromotion = PromotionRequest(square: index, origin: finalOrigin, side: movingPiece.side,
                                                        movingName: finalMovingName, captureNote: finalCaptureNote, options: options)
                    clearSelection()
                    return
                }
                finishMove(origin: finalOrigin, destination: index, side: movingPiece.side,
                           movingName: finalMovingName, captureNote: finalCaptureNote)
                return
            }
            if chainCaptureSquare != nil { return }
            if let tappedPiece = squares[index], tappedPiece.side == movingPiece.side {
                selectSquare(index)
            } else {
                clearSelection()
            }
            return
        }

        if let piece = squares[index], piece.side == currentTurn { selectSquare(index) }
    }

    func choosePromotion(_ definition: PieceDefinition) {
        guard let request = pendingPromotion, request.options.contains(where: { $0.id == definition.id }),
              squares.indices.contains(request.square), var piece = squares[request.square] else { return }
        piece.definition = definition
        squares[request.square] = piece
        pendingPromotion = nil
        finishMove(origin: request.origin, destination: request.square, side: request.side,
                   movingName: request.movingName, captureNote: request.captureNote)
    }

    private func finishMove(origin: Int, destination: Int, side: PieceSide, movingName: String, captureNote: String) {
        moveLog.append("\(moveLog.count + 1). \(side.rawValue) \(movingName): \(squareName(origin)) → \(squareName(destination))\(captureNote)")
        chainCaptureSquare = nil
        chainOrigin = nil
        chainMovingName = nil
        chainCaptureNote = ""
        currentTurn = side == .white ? .black : .white
        refreshGameStatus()
        clearSelection()
    }

    private func promotionOptions(for definition: PieceDefinition) -> [PieceDefinition] {
        if definition.isStandardPawn { return standardPromotionPieces() }
        return definition.promotionTargets.compactMap { target in
            if target.hasPrefix("custom:"), let id = UUID(uuidString: String(target.dropFirst("custom:".count))) {
                return pieceLibrary.first(where: { $0.id == id })
            }
            if target.hasPrefix("standard:") {
                let name = String(target.dropFirst("standard:".count)).lowercased()
                return standardPromotionPieces().first(where: { $0.name.lowercased() == name })
            }
            return nil
        }
    }

    private func standardPromotionPieces() -> [PieceDefinition] {
        let orthogonal = [MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                          MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1)]
        let diagonal = [MovementVector(file: 1, rank: 1), MovementVector(file: -1, rank: 1),
                        MovementVector(file: 1, rank: -1), MovementVector(file: -1, rank: -1)]
        return [
            PieceDefinition(name: "Knight", symbol: "♞", movementKind: .jump,
                vectors: [MovementVector(file: 2, rank: 1), MovementVector(file: 1, rank: 2), MovementVector(file: -1, rank: 2), MovementVector(file: -2, rank: 1), MovementVector(file: -2, rank: -1), MovementVector(file: -1, rank: -2), MovementVector(file: 1, rank: -2), MovementVector(file: 2, rank: -1)]),
            PieceDefinition(name: "Rook", symbol: "♜", movementKind: .slide, vectors: orthogonal),
            PieceDefinition(name: "Queen", symbol: "♛", movementKind: .slide, vectors: orthogonal + diagonal),
            PieceDefinition(name: "Bishop", symbol: "♝", movementKind: .slide, vectors: diagonal)
        ]
    }
    private func activateSpecialAbility(at source: Int) {
        guard squares.indices.contains(source), let piece = squares[source] else { return }
        let blocks = piece.definition.specialAttackBlocks
        guard blocks.contains(where: { $0.kind == .event }),
              blocks.contains(where: { $0.kind == .effect }) else { return }

        let targetBlock = blocks.first(where: { $0.kind == .target })
        let range = targetBlock?.range ?? blocks.first(where: { $0.kind == .condition })?.range ?? 3
        let mode = targetBlock?.targetMode ?? .nearestEnemy
        let sourceFile = source % boardWidth
        let sourceRank = source / boardWidth
        var targets: [Int] = []
        for index in squares.indices {
            let distance = max(abs(index % boardWidth - sourceFile), abs(index / boardWidth - sourceRank))
            guard distance <= range else { continue }
            switch mode {
            case .nearestEnemy:
                if let other = squares[index], other.side != piece.side,
                   !isRoyalPiece(other) { targets.append(index) }
            case .nearestAlly:
                if index != source, let other = squares[index], other.side == piece.side,
                   !isRoyalPiece(other) { targets.append(index) }
            case .nearestAny:
                if index != source, let other = squares[index],
                   !isRoyalPiece(other) { targets.append(index) }
            case .allEnemies:
                if let other = squares[index], other.side != piece.side,
                   !isRoyalPiece(other) { targets.append(index) }
            case .allAllies:
                if index != source, let other = squares[index], other.side == piece.side,
                   !isRoyalPiece(other) { targets.append(index) }
            case .nearestEmptySquare:
                if squares[index] == nil { targets.append(index) }
            case .selfPiece:
                if index == source { targets.append(index) }
            }
        }

        for block in blocks where block.kind == .condition {
            switch block.condition {
            case .always: break
            case .enemyInRange:
                let found = squares.indices.contains(where: { index in
                    guard index != source, let other = squares[index], other.side != piece.side else { return false }
                    return max(abs(index % boardWidth - sourceFile), abs(index / boardWidth - sourceRank)) <= block.range
                })
                if !found { targets = [] }
            case .allyInRange:
                let found = squares.indices.contains(where: { index in
                    guard index != source, let other = squares[index], other.side == piece.side else { return false }
                    return max(abs(index % boardWidth - sourceFile), abs(index / boardWidth - sourceRank)) <= block.range
                })
                if !found { targets = [] }
            case .targetIsEnemy:
                targets = targets.filter { index in squares[index].map { $0.side != piece.side } ?? false }
            case .targetIsAlly:
                targets = targets.filter { index in squares[index].map { $0.side == piece.side } ?? false }
            case .targetSquareEmpty:
                targets = targets.filter { squares[$0] == nil }
            }
        }

        if mode == .nearestEnemy || mode == .nearestAlly || mode == .nearestAny || mode == .nearestEmptySquare {
            if let nearest = targets.map({ max(abs($0 % boardWidth - sourceFile), abs($0 / boardWidth - sourceRank)) }).min() {
                targets = targets.filter { max(abs($0 % boardWidth - sourceFile), abs($0 / boardWidth - sourceRank)) == nearest }
            }
        }

        guard !targets.isEmpty else {
            gameStatus = NSLocalizedString("No valid ability targets", comment: "")
            return
        }
        specialAbilitySource = source
        specialAbilityTargets = Set(targets)
        selectedSquare = source
        legalTargets = []
        gameStatus = NSLocalizedString("Ability ready · choose a highlighted target", comment: "")
    }

    private func performSpecialAbility(from source: Int, to targetIndex: Int) {
        guard squares.indices.contains(source), squares.indices.contains(targetIndex),
              let originalPiece = squares[source],
              specialAbilityTargets.contains(targetIndex) else { return }
        let blocks = originalPiece.definition.specialAttackBlocks
        let actionBlocks = blocks.filter { $0.kind == .effect }
        guard !actionBlocks.isEmpty else { return }

        let targetBlock = blocks.first(where: { $0.kind == .target })
        let targetMode = targetBlock?.targetMode ?? .nearestEnemy
        let executionTargets = (targetMode == .allEnemies || targetMode == .allAllies)
            ? specialAbilityTargets.sorted()
            : [targetIndex]

        let chosenTargetName = squares[targetIndex]?.definition.name ?? NSLocalizedString("Empty square", comment: "")
        saveSnapshot()
        var currentSource = source
        var didAnything = false

        for chosenTarget in executionTargets {
            var currentTarget = chosenTarget
            let originalTargetSquare = chosenTarget
            for action in actionBlocks {
                guard squares.indices.contains(currentSource), let actingPiece = squares[currentSource] else { continue }
                switch action.effect {
                case .capture:
                    if let captured = squares[currentTarget], captured.side != actingPiece.side,
                       !isRoyalPiece(captured) {
                        squares[currentTarget] = nil
                        if actingPiece.side == .white { capturedByWhite.append(captured) }
                        else { capturedByBlack.append(captured) }
                        didAnything = true
                    }
                case .push, .pull:
                    guard let target = squares[currentTarget], target.side != actingPiece.side,
                          !isRoyalPiece(target) else { continue }
                    let sx = currentSource % boardWidth, sy = currentSource / boardWidth
                    let tx = currentTarget % boardWidth, ty = currentTarget / boardWidth
                    let direction = action.effect == .push ? 1 : -1
                    let dx = (tx == sx ? 0 : (tx > sx ? 1 : -1)) * direction
                    let dy = (ty == sy ? 0 : (ty > sy ? 1 : -1)) * direction
                    let landingFile = tx + dx
                    let landingRank = ty + dy
                    guard (0..<boardWidth).contains(landingFile), (0..<boardHeight).contains(landingRank) else { continue }
                    let landing = landingRank * boardWidth + landingFile
                    if squares[landing] == nil {
                        var movedTarget = target
                        movedTarget.hasMoved = true
                        squares[currentTarget] = nil
                        squares[landing] = movedTarget
                        currentTarget = landing
                        didAnything = true
                    }
                case .swap:
                    guard currentTarget != currentSource, let target = squares[currentTarget],
                          !isRoyalPiece(target) else { continue }
                    let oldSource = currentSource
                    var movedTarget = target
                    var movedActor = actingPiece
                    movedTarget.hasMoved = true
                    movedActor.hasMoved = true
                    squares[currentSource] = movedTarget
                    squares[currentTarget] = movedActor
                    currentSource = currentTarget
                    currentTarget = oldSource
                    didAnything = true
                case .teleport:
                    guard currentTarget != currentSource, squares[currentTarget] == nil else { continue }
                    var movedActor = actingPiece
                    movedActor.hasMoved = true
                    squares[currentTarget] = movedActor
                    squares[currentSource] = nil
                    currentSource = currentTarget
                    didAnything = true
                case .burstCapture:
                    let centerFile = currentTarget % boardWidth
                    let centerRank = currentTarget / boardWidth
                    let victims = squares.indices.filter { index in
                        guard let victim = squares[index], victim.side != actingPiece.side,
                              !isRoyalPiece(victim) else { return false }
                        return max(abs(index % boardWidth - centerFile), abs(index / boardWidth - centerRank)) <= action.range
                    }
                    for victimIndex in victims {
                        guard let victim = squares[victimIndex] else { continue }
                        squares[victimIndex] = nil
                        if actingPiece.side == .white { capturedByWhite.append(victim) }
                        else { capturedByBlack.append(victim) }
                        didAnything = true
                    }
                case .cloneSelf:
                    let cloneSquare = squares[originalTargetSquare] == nil ? originalTargetSquare : currentTarget
                    guard cloneSquare != currentSource, squares.indices.contains(cloneSquare),
                          squares[cloneSquare] == nil else { continue }
                    squares[cloneSquare] = BoardPiece(definition: actingPiece.definition, side: actingPiece.side, hasMoved: true)
                    didAnything = true
                case .leapBehind:
                    guard let target = squares[currentTarget], target.side != actingPiece.side,
                          target.definition.name.lowercased() != "king" else { continue }
                    let sx = currentSource % boardWidth, sy = currentSource / boardWidth
                    let tx = currentTarget % boardWidth, ty = currentTarget / boardWidth
                    let landingFile = tx + (tx == sx ? 0 : (tx > sx ? 1 : -1))
                    let landingRank = ty + (ty == sy ? 0 : (ty > sy ? 1 : -1))
                    guard (0..<boardWidth).contains(landingFile), (0..<boardHeight).contains(landingRank) else { continue }
                    let landing = landingRank * boardWidth + landingFile
                    if squares[landing] == nil {
                        var movedActor = actingPiece
                        movedActor.hasMoved = true
                        squares[landing] = movedActor
                        squares[currentSource] = nil
                        currentSource = landing
                        didAnything = true
                    }
                }
            }
        }

        guard didAnything else {
            history.removeLast()
            canUndo = !history.isEmpty
            gameStatus = NSLocalizedString("Ability had no effect", comment: "")
            clearSelection()
            return
        }
        if isKingInCheck(side: originalPiece.side) {
            undoMove()
            gameStatus = NSLocalizedString("Ability would leave your king in check", comment: "")
            return
        }

        let actionNames = actionBlocks.map { NSLocalizedString($0.effect.rawValue, comment: "") }.joined(separator: " + ")
        let targetSummary = executionTargets.count > 1
            ? "\(executionTargets.count) " + NSLocalizedString("targets", comment: "")
            : chosenTargetName
        moveLog.append("\(moveLog.count + 1). \(originalPiece.side.rawValue) \(originalPiece.definition.name) · \(actionNames) → \(targetSummary)")
        currentTurn = originalPiece.side == .white ? .black : .white
        clearSelection()
        refreshGameStatus()
    }

    private func selectSquare(_ index: Int) {
        selectedSquare = index
        legalTargets = Set(legalMoves(from: index))
    }

    private func clearSelection() {
        selectedSquare = nil
        legalTargets = []
        specialAbilitySource = nil
        specialAbilityTargets = []
    }

    private func squareName(_ index: Int) -> String {
        let file = index % boardWidth
        let rank = boardHeight - (index / boardWidth)
        let fileScalar = UnicodeScalar(97 + file) ?? UnicodeScalar(97)!
        return "\(Character(fileScalar))\(rank)"
    }

    private func queenDefinition() -> PieceDefinition {
        let vectors = [
            MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
            MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1),
            MovementVector(file: 1, rank: 1), MovementVector(file: -1, rank: 1),
            MovementVector(file: 1, rank: -1), MovementVector(file: -1, rank: -1)
        ]
        return PieceDefinition(name: "Queen", symbol: "♛", movementKind: .slide,
                               vectors: vectors, color: .gold)
    }

    private func checkerCaptureVictimIndex(from origin: Int, to destination: Int, piece: BoardPiece) -> Int? {
        guard piece.definition.usesCheckersCapture else { return nil }
        let definition = piece.definition
        let startFile = origin % boardWidth
        let startRank = origin / boardWidth
        let endFile = destination % boardWidth
        let endRank = destination / boardWidth
        for vector in (definition.captureVectors ?? definition.vectors) where vector.file != 0 || vector.rank != 0 {
            let x = definition.mirrorsXForBlack && piece.side == .black ? -vector.file : vector.file
            let y = definition.mirrorsForBlack && piece.side == .black ? -vector.rank : vector.rank
            var dx = x, dy = y
            if (vector.movementKind ?? definition.movementKind) == .slide {
                var a = abs(dx), b = abs(dy)
                while b != 0 { let remainder = a % b; a = b; b = remainder }
                let divisor = max(1, a)
                dx /= divisor; dy /= divisor
            }
            if endFile == startFile + dx * 2 && endRank == startRank + dy * 2 {
                let middleFile = startFile + dx
                let middleRank = startRank + dy
                guard (0..<boardWidth).contains(middleFile), (0..<boardHeight).contains(middleRank) else { continue }
                let middle = middleRank * boardWidth + middleFile
                if let occupant = squares[middle], occupant.side != piece.side,
                   !isRoyalPiece(occupant), squares[destination] == nil {
                    return middle
                }
            }
        }
        return nil
    }

    private func legalMoves(from index: Int) -> [Int] {
        guard let piece = squares[index] else { return [] }
        var candidates = pseudoLegalMoves(from: index)
        if chainCaptureSquare == nil {
            candidates.append(contentsOf: castlingDestinations(from: index))
        }
        if chainCaptureSquare == index {
            candidates = candidates.filter { checkerCaptureVictimIndex(from: index, to: $0, piece: piece) != nil }
        }

        let sideHasRoyalPiece = squares.contains(where: {
            $0?.side == piece.side && ($0?.definition.isRoyalTarget ?? false)
        })

        return candidates.filter { target in
            // Royal pieces are never captured, even if the attacking side has no royal piece.
            if let targetPiece = squares[target], isRoyalPiece(targetPiece) { return false }
            let victim = checkerCaptureVictimIndex(from: index, to: target, piece: piece)
            let captured = squares[target]
            let jumped = victim.flatMap { squares[$0] }
            if let jumped, isRoyalPiece(jumped) { return false }
            guard sideHasRoyalPiece else { return true }
            if isCastlingMove(from: index, to: target) {
                return castlingDestinations(from: index).contains(target)
            }
            if let victim { squares[victim] = nil }
            squares[target] = piece
            squares[index] = nil
            let safe = !isKingInCheck(side: piece.side)
            squares[index] = piece
            squares[target] = captured
            if let victim { squares[victim] = jumped }
            return safe
        }
    }

    private func isCastlingMove(from origin: Int, to destination: Int) -> Bool {
        guard boardWidth == 8, boardHeight == 8,
              origin / boardWidth == destination / boardWidth,
              let king = squares[origin],
              king.definition.isRoyalTarget, king.definition.canCastle else { return false }
        return abs((destination % boardWidth) - (origin % boardWidth)) == 2
    }

    private func castlingDestinations(from index: Int) -> [Int] {
        guard boardWidth == 8, boardHeight == 8,
              squares.indices.contains(index),
              let king = squares[index],
              king.definition.isRoyalTarget, king.definition.canCastle,
              !king.hasMoved,
              index % boardWidth == 4,
              index / boardWidth == (king.side == .white ? 7 : 0),
              chainCaptureSquare == nil,
              !isKingInCheck(side: king.side) else { return [] }

        let rank = index / boardWidth
        var destinations: [Int] = []
        for kingSide in [true, false] {
            let rookFile = kingSide ? 7 : 0
            let rookIndex = rank * boardWidth + rookFile
            guard let rook = squares[rookIndex],
                  rook.side == king.side,
                  rook.definition.canCastle,
                  !rook.hasMoved else { continue }

            let requiredEmptyFiles = kingSide ? [5, 6] : [1, 2, 3]
            guard requiredEmptyFiles.allSatisfy({ squares[rank * boardWidth + $0] == nil }) else { continue }

            let transitFile = kingSide ? 5 : 3
            let destinationFile = kingSide ? 6 : 2
            let transit = rank * boardWidth + transitFile
            let destination = rank * boardWidth + destinationFile
            guard kingIsSafeAfterMoving(from: index, to: transit),
                  kingIsSafeAfterMoving(from: index, to: destination) else { continue }
            destinations.append(destination)
        }
        return destinations
    }

    private func kingIsSafeAfterMoving(from origin: Int, to destination: Int) -> Bool {
        guard let king = squares[origin] else { return false }
        let occupant = squares[destination]
        var movedKing = king
        movedKing.hasMoved = true
        squares[destination] = movedKing
        squares[origin] = nil
        let safe = !isKingInCheck(side: king.side)
        squares[origin] = king
        squares[destination] = occupant
        return safe
    }

    private func isRoyalPiece(_ piece: BoardPiece) -> Bool {
        piece.definition.isRoyalTarget
    }

    private func isKingInCheck(side: PieceSide) -> Bool {
        let royalSquares = squares.indices.filter { index in
            guard let piece = squares[index] else { return false }
            return piece.side == side && isRoyalPiece(piece)
        }
        guard !royalSquares.isEmpty else { return false }
        let opponent: PieceSide = side == .white ? .black : .white
        for index in squares.indices {
            guard let attacker = squares[index], attacker.side == opponent else { continue }
            let attackedSquares = Set(pseudoLegalMoves(from: index))
            if royalSquares.contains(where: { attackedSquares.contains($0) }) { return true }
        }
        return false
    }

    private func refreshGameStatus() {
        let side = currentTurn
        let hasRoyalPiece = squares.contains(where: {
            $0?.side == side && ($0?.definition.isRoyalTarget ?? false)
        })
        guard hasRoyalPiece else {
            gameStatus = "\(side.rawValue) to move"
            return
        }
        let inCheck = isKingInCheck(side: side)
        var hasMove = false
        for index in squares.indices {
            if let piece = squares[index], piece.side == side, !legalMoves(from: index).isEmpty {
                hasMove = true
                break
            }
        }
        if !hasMove {
            gameStatus = inCheck ? "Checkmate — \(side == .white ? "Black" : "White") wins" : "Stalemate"
        } else {
            gameStatus = inCheck ? "Check — \(side.rawValue) to move" : "\(side.rawValue) to move"
        }
    }


    private func firstSpecialMoveID(from origin: Int, to destination: Int, piece: BoardPiece) -> UUID? {
        let definition = piece.definition
        guard definition.firstSpecialMovesEnabled else { return nil }
        let dx = destination % boardWidth - origin % boardWidth
        let dy = destination / boardWidth - origin / boardWidth
        for vector in definition.firstSpecialMoves where !piece.usedFirstSpecialMoveIDs.contains(vector.id) {
            let vx = definition.mirrorsXForBlack && piece.side == .black ? -vector.file : vector.file
            let vy = definition.mirrorsForBlack && piece.side == .black ? -vector.rank : vector.rank
            guard vx != 0 || vy != 0 else { continue }
            let kind = vector.movementKind ?? definition.movementKind
            if kind == .slide {
                var a = abs(vx), b = abs(vy)
                while b != 0 { let r = a % b; a = b; b = r }
                let divisor = max(1, a)
                let sx = vx / divisor, sy = vy / divisor
                guard dx * sy == dy * sx,
                      (dx == 0 || dx.signum() == sx.signum()),
                      (dy == 0 || dy.signum() == sy.signum()) else { continue }
                let distance = sx != 0 ? dx / sx : dy / sy
                let limit = vector.maxDistance ?? definition.maxDistance
                if distance > 0 && (limit == 0 || distance <= limit) { return vector.id }
            } else if dx == vx && dy == vy {
                return vector.id
            }
        }
        return nil
    }

    private func pseudoLegalMoves(from index: Int) -> [Int] {
        guard let piece = squares[index] else { return [] }
        let startFile = index % boardWidth
        let startRank = index / boardWidth
        var result: [Int] = []

        let definition = piece.definition
        let availableFirstMoves = definition.firstSpecialMovesEnabled && !piece.hasMoved
            ? definition.firstSpecialMoves.filter { !piece.usedFirstSpecialMoveIDs.contains($0.id) }
            : []
        let movementVectors = definition.vectors + availableFirstMoves
        if definition.name.lowercased() == "pawn" {
            let direction = piece.side == .white ? -1 : 1
            let oneRank = startRank + direction
            if (0..<boardHeight).contains(oneRank) {
                let oneStep = oneRank * boardWidth + startFile
                if squares[oneStep] == nil {
                    result.append(oneStep)
                    let startingRank = piece.side == .white ? boardHeight - 2 : 1
                    let twoRank = startRank + direction * 2
                    if !piece.hasMoved && startRank == startingRank && (0..<boardHeight).contains(twoRank) {
                        let twoStep = twoRank * boardWidth + startFile
                        if squares[twoStep] == nil { result.append(twoStep) }
                    }
                }
            }
            if definition.canCapture {
                for fileOffset in [-1, 1] {
                    let targetFile = startFile + fileOffset
                    guard (0..<boardWidth).contains(targetFile), (0..<boardHeight).contains(oneRank) else { continue }
                    let target = oneRank * boardWidth + targetFile
                    if let occupant = squares[target], occupant.side != piece.side { result.append(target) }
                }
            }
            return result
        }
        let boardLimit = max(boardWidth, boardHeight)

        func directedFile(_ vector: MovementVector) -> Int {
            definition.mirrorsXForBlack && piece.side == .black ? -vector.file : vector.file
        }
        func directedRank(_ vector: MovementVector) -> Int {
            definition.mirrorsForBlack && piece.side == .black ? -vector.rank : vector.rank
        }
        func distanceLimit(for vector: MovementVector) -> Int {
            let kind = vector.movementKind ?? definition.movementKind
            guard kind == .slide else { return 1 }
            let configuredRange = vector.maxDistance ?? definition.maxDistance
            return configuredRange == 0 ? boardLimit : min(configuredRange, boardLimit)
        }

        // Slide vectors define a ray, not a repeated long jump:
        // (0, 6) becomes (0, 1), while (2, 1) keeps its slope.
        func slideDelta(_ x: Int, _ y: Int) -> (Int, Int) {
            var a = abs(x)
            var b = abs(y)
            while b != 0 {
                let remainder = a % b
                a = b
                b = remainder
            }
            let divisor = max(1, a)
            return (x / divisor, y / divisor)
        }

        func delta(for vector: MovementVector, kind: MovementKind) -> (Int, Int) {
            let x = directedFile(vector)
            let y = directedRank(vector)
            return kind == .slide ? slideDelta(x, y) : (x, y)
        }

        func stepPathIsClear(toFile: Int, toRank: Int) -> Bool {
            var x = startFile
            var y = startRank
            let dx = abs(toFile - startFile)
            let dy = abs(toRank - startRank)
            let sx = startFile < toFile ? 1 : -1
            let sy = startRank < toRank ? 1 : -1
            var error = dx - dy
            while x != toFile || y != toRank {
                let twiceError = 2 * error
                if twiceError > -dy { error -= dy; x += sx }
                if twiceError < dx { error += dx; y += sy }
                if x == toFile && y == toRank { break }
                if (0..<boardWidth).contains(x), (0..<boardHeight).contains(y),
                   squares[y * boardWidth + x] != nil { return false }
            }
            return true
        }

        if definition.usesCheckersCapture {
            // Draughts-style capture: jump over one adjacent enemy and land on the empty square beyond.
            if definition.canCapture {
                for vector in (definition.captureVectors ?? definition.vectors) where vector.file != 0 || vector.rank != 0 {
                    let kind = vector.movementKind ?? definition.movementKind
                    let step = delta(for: vector, kind: kind)
                    let middleFile = startFile + step.0
                    let middleRank = startRank + step.1
                    let landingFile = startFile + step.0 * 2
                    let landingRank = startRank + step.1 * 2
                    guard (0..<boardWidth).contains(middleFile), (0..<boardHeight).contains(middleRank),
                          (0..<boardWidth).contains(landingFile), (0..<boardHeight).contains(landingRank) else { continue }
                    let middle = middleRank * boardWidth + middleFile
                    let landing = landingRank * boardWidth + landingFile
                    if let jumped = squares[middle], jumped.side != piece.side, squares[landing] == nil {
                        result.append(landing)
                    }
                }
            }
            // Ordinary movement remains available independently of the checkers capture rule.
            if definition.canMoveToEmpty {
                for vector in movementVectors where vector.file != 0 || vector.rank != 0 {
                    let kind = vector.movementKind ?? definition.movementKind
                    let limit = distanceLimit(for: vector)
                    for distance in 1...limit {
                        let file = startFile + delta(for: vector, kind: kind).0 * distance
                        let rank = startRank + delta(for: vector, kind: kind).1 * distance
                        guard (0..<boardWidth).contains(file), (0..<boardHeight).contains(rank) else { break }
                        let target = rank * boardWidth + file
                        if kind != .jump && !stepPathIsClear(toFile: file, toRank: rank) { break }
                        if squares[target] != nil { break }
                        result.append(target)
                        if kind != .slide { break }
                    }
                }
            }
            return result
        }

        if let captureVectors = definition.captureVectors {
            // Movement vectors only move to empty squares; capture vectors only attack enemies.
            if definition.canMoveToEmpty {
                for vector in movementVectors where vector.file != 0 || vector.rank != 0 {
                    let kind = vector.movementKind ?? definition.movementKind
                    let limit = distanceLimit(for: vector)
                    for distance in 1...limit {
                        let file = startFile + delta(for: vector, kind: kind).0 * distance
                        let rank = startRank + delta(for: vector, kind: kind).1 * distance
                        guard (0..<boardWidth).contains(file), (0..<boardHeight).contains(rank) else { break }
                        let target = rank * boardWidth + file
                        if kind != .jump && !stepPathIsClear(toFile: file, toRank: rank) { break }
                        if squares[target] != nil { break }
                        result.append(target)
                        if kind != .slide { break }
                    }
                }
            }

            if definition.canCapture {
                for vector in captureVectors where vector.file != 0 || vector.rank != 0 {
                    let kind = vector.movementKind ?? definition.movementKind
                    let limit = distanceLimit(for: vector)
                    for distance in 1...limit {
                        let file = startFile + delta(for: vector, kind: kind).0 * distance
                        let rank = startRank + delta(for: vector, kind: kind).1 * distance
                        guard (0..<boardWidth).contains(file), (0..<boardHeight).contains(rank) else { break }
                        let target = rank * boardWidth + file
                        if kind != .jump && !stepPathIsClear(toFile: file, toRank: rank) { break }
                        if let occupant = squares[target] {
                            if occupant.side != piece.side { result.append(target) }
                            break
                        }
                        if kind != .slide { break }
                    }
                }
            }
        } else {
            for vector in movementVectors where vector.file != 0 || vector.rank != 0 {
                let kind = vector.movementKind ?? definition.movementKind
                let limit = distanceLimit(for: vector)
                for distance in 1...limit {
                    let file = startFile + delta(for: vector, kind: kind).0 * distance
                    let rank = startRank + delta(for: vector, kind: kind).1 * distance
                    guard (0..<boardWidth).contains(file), (0..<boardHeight).contains(rank) else { break }
                    let target = rank * boardWidth + file
                    if kind != .jump && !stepPathIsClear(toFile: file, toRank: rank) { break }
                    if let occupant = squares[target] {
                        if occupant.side != piece.side && definition.canCapture { result.append(target) }
                        break
                    } else if definition.canMoveToEmpty {
                        result.append(target)
                    }
                    if kind != .slide { break }
                }
            }
        }
        return result
    }
}
