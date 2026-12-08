import SwiftUI

struct ContentView: View {
    @StateObject private var board = BoardModel()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            BoardScreen(board: board)
                .tabItem { Label("Match", systemImage: "square.grid.3x3") }
                .tag(0)
            PieceWorkshopScreen(board: board)
                .tabItem { Label("Workshop", systemImage: "slider.horizontal.3") }
                .tag(1)
        }
        .tint(Color(red: 0.20, green: 0.43, blue: 0.66))
    }
}

struct BoardScreen: View {
    @ObservedObject var board: BoardModel
    @State private var presetName = "My Board"

    private let light = Color(red: 0.91, green: 0.90, blue: 0.86)
    private let dark = Color(red: 0.55, green: 0.59, blue: 0.56)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Custom match").font(.title2.weight(.semibold))
                        Text(board.spawnMode ? "Tap a square to spawn a piece" : board.gameStatus + " · Choose a piece")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        board.spawnMode.toggle()
                    } label: {
                        Label(board.spawnMode ? "Done" : "Spawn", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 13).padding(.vertical, 9)
                            .background(board.spawnMode ? Color.blue.opacity(0.14) : Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }

                Picker("Board size", selection: Binding(
                    get: { "\(board.boardWidth)×\(board.boardHeight)" },
                    set: { value in
                        let dimensions = value.split(separator: "×").compactMap { Int($0) }
                        if dimensions.count == 2 {
                            board.setBoardSize(width: dimensions[0], height: dimensions[1])
                        }
                    }
                )) {
                    ForEach(["6×6", "8×8", "10×10", "12×12"], id: \.self) { size in
                        Text(size).tag(size)
                    }
                }
                .pickerStyle(.segmented)

                HStack(spacing: 8) {
                    TextField("Board name", text: $presetName)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        board.saveCurrentBoard(named: presetName)
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .disabled(presetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Menu {
                        if board.savedBoards.isEmpty {
                            Text("No saved boards")
                        } else {
                            ForEach(board.savedBoards) { preset in
                                Button(preset.name) { board.loadBoard(preset) }
                            }
                            Menu("Delete saved board") {
                                ForEach(board.savedBoards) { preset in
                                    Button(preset.name, role: .destructive) {
                                        board.deleteBoard(preset)
                                    }
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "folder")
                            .padding(8)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                GeometryReader { geometry in
                    let cellSize = geometry.size.width / CGFloat(board.boardWidth)
                    VStack(spacing: 0) {
                        ForEach(0..<board.boardHeight, id: \.self) { rank in
                            HStack(spacing: 0) {
                                ForEach(0..<board.boardWidth, id: \.self) { file in
                                    let index = rank * board.boardWidth + file
                                    Button {
                                        board.tapSquare(index)
                                    } label: {
                                        ZStack {
                                            (rank + file).isMultiple(of: 2) ? light : dark
                                            if board.legalTargets.contains(index) {
                                                Circle().fill(Color.blue.opacity(0.42)).padding(cellSize * 0.22)
                                            }
                                            if board.selectedSquare == index {
                                                Color.blue.opacity(0.28)
                                            }
                                            if let piece = board.squares[index] {
                                                PieceToken(definition: piece.definition, size: cellSize * 0.76, side: piece.side)
                                            }
                                        }
                                        .frame(width: cellSize, height: cellSize)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.primary.opacity(0.12), lineWidth: 1))
                }
                .aspectRatio(CGFloat(board.boardWidth) / CGFloat(board.boardHeight), contentMode: .fit)
                .frame(maxWidth: .infinity)

                if board.spawnMode {
                    VStack(spacing: 10) {
                        Picker("Side", selection: $board.spawnSide) {
                            ForEach(PieceSide.allCases) { side in Text(side.rawValue).tag(side) }
                        }
                        .pickerStyle(.segmented)
                        HStack {
                            Text("Spawning: \\(board.selectedPiece.symbol) \\(board.selectedPiece.name)")
                            Spacer()
                        }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    }
                } else {
                    Text("King safety is enforced; checkmate and stalemate end the match. Pawns can double-step and promote to a Queen.")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 12) {
                    Button {
                        board.undoMove()
                    } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                    }
                    .disabled(!board.canUndo)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Captured by White: \(board.capturedByWhite.count)")
                        Text("Captured by Black: \(board.capturedByBlack.count)")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if !board.moveLog.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Move history").font(.subheadline.weight(.semibold))
                        ForEach(Array(board.moveLog.suffix(5).enumerated()), id: \.offset) { _, move in
                            Text(move).font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack {
                    Button("Clear board", role: .destructive) { board.clearBoard() }
                    Spacer()
                    Button("Reset") { board.resetBoard() }
                }
                .font(.subheadline.weight(.medium))
                Spacer(minLength: 0)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Custom Chess")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct PieceWorkshopScreen: View {
    @ObservedObject var board: BoardModel
    @State private var customName = "My Piece"
    @State private var customSymbol = "✦"
    @State private var movementKind: MovementKind = .step
    @State private var customVectors = [MovementVector(file: 1, rank: 0)]
    @State private var usesSeparateCaptureVectors = false
    @State private var customCaptureVectors = [MovementVector(file: -1, rank: -1), MovementVector(file: 1, rank: -1)]
    @State private var canCapture = true
    @State private var canMoveToEmpty = true
    @State private var pieceShape: PieceShape = .star
    @State private var pieceColor: PieceColor = .purple
    @State private var mirrorsForBlack = false
    @State private var editingID: UUID?

    private var previewDefinition: PieceDefinition {
        PieceDefinition(id: editingID ?? UUID(),
                        name: customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "My Piece" : customName,
                        symbol: customSymbol.isEmpty ? "✦" : customSymbol,
                        movementKind: movementKind,
                        vectors: customVectors,
                        captureVectors: usesSeparateCaptureVectors ? customCaptureVectors : nil,
                        canCapture: canCapture,
                        canMoveToEmpty: canMoveToEmpty,
                        shape: pieceShape,
                        color: pieceColor,
                        mirrorsForBlack: mirrorsForBlack)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Piece preview") {
                    HStack(spacing: 16) {
                        PieceToken(definition: previewDefinition, size: 58)
                            .frame(width: 76, height: 76)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading) {
                            Text(customName.isEmpty ? "My Piece" : customName).font(.headline)
                            Text("\(movementKind.rawValue) · \(customVectors.count) movement vectors")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Appearance") {
                    TextField("Piece name", text: $customName)
                    TextField("Symbol (text character)", text: $customSymbol)
                    Picker("Shape", selection: $pieceShape) {
                        ForEach(PieceShape.allCases) { shape in
                            Text(shape.rawValue).tag(shape)
                        }
                    }
                    Picker("Color", selection: $pieceColor) {
                        ForEach(PieceColor.allCases) { color in
                            Text(color.rawValue).tag(color)
                        }
                    }
                }

                Section {
                    Picker("Movement type", selection: $movementKind) {
                        ForEach(MovementKind.allCases) { kind in Text(kind.rawValue).tag(kind) }
                    }
                    Text(movementDescription)
                        .font(.footnote).foregroundStyle(.secondary)
                    Toggle("Can capture enemy pieces", isOn: $canCapture)
                    Toggle("Can move to empty squares", isOn: $canMoveToEmpty)
                    Toggle("Use separate capture vectors", isOn: $usesSeparateCaptureVectors)
                    Toggle("Mirror rank direction for Black", isOn: $mirrorsForBlack)
                } header: {
                    Text("Movement rules")
                }

                Section {
                    if customVectors.isEmpty {
                        Text("Add at least one vector. (0, 0) is not a valid move.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    ForEach(customVectors.indices, id: \.self) { index in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Vector \(index + 1)").font(.subheadline.weight(.medium))
                                Spacer()
                                Button(role: .destructive) {
                                    customVectors.remove(at: index)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .labelStyle(.iconOnly)
                            }
                            Stepper("Files: \(customVectors[index].file)",
                                    value: $customVectors[index].file, in: -7...7)
                            Stepper("Ranks: \(customVectors[index].rank)",
                                    value: $customVectors[index].rank, in: -7...7)
                        }
                    }
                    Button {
                        customVectors.append(MovementVector(file: 1, rank: 0))
                    } label: {
                        Label("Add movement vector", systemImage: "plus.circle")
                    }
                } header: {
                    Text("Movement vectors")
                } footer: {
                    Text("File changes move horizontally; rank changes move vertically. Positive rank points down the board. Slide repeats each vector until a piece or board edge blocks it.")
                }


                if usesSeparateCaptureVectors {
                    Section {
                        if customCaptureVectors.isEmpty {
                            Text("Add at least one capture vector.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        ForEach(customCaptureVectors.indices, id: \.self) { index in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Capture vector \(index + 1)").font(.subheadline.weight(.medium))
                                    Spacer()
                                    Button(role: .destructive) {
                                        customCaptureVectors.remove(at: index)
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                    .labelStyle(.iconOnly)
                                }
                                Stepper("Files: \(customCaptureVectors[index].file)",
                                        value: $customCaptureVectors[index].file, in: -7...7)
                                Stepper("Ranks: \(customCaptureVectors[index].rank)",
                                        value: $customCaptureVectors[index].rank, in: -7...7)
                            }
                        }
                        Button {
                            customCaptureVectors.append(MovementVector(file: 1, rank: 1))
                        } label: {
                            Label("Add capture vector", systemImage: "plus.circle")
                        }
                    } header: {
                        Text("Capture vectors")
                    } footer: {
                        Text("These vectors only attack occupied enemy squares. Sliding capture vectors pass over empty squares and stop at the first piece.")
                    }
                }

                Section("Quick presets") {
                    Button("Orthogonal") {
                        customVectors = [MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                                         MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1)]
                    }
                    Button("Diagonal") {
                        customVectors = [MovementVector(file: 1, rank: 1), MovementVector(file: -1, rank: 1),
                                         MovementVector(file: 1, rank: -1), MovementVector(file: -1, rank: -1)]
                    }
                    Button("All directions") {
                        customVectors = [
                            MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                            MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1),
                            MovementVector(file: 1, rank: 1), MovementVector(file: -1, rank: 1),
                            MovementVector(file: 1, rank: -1), MovementVector(file: -1, rank: -1)
                        ]
                    }
                    Button("Knight jumps") {
                        customVectors = [
                            MovementVector(file: 2, rank: 1), MovementVector(file: 1, rank: 2),
                            MovementVector(file: -1, rank: 2), MovementVector(file: -2, rank: 1),
                            MovementVector(file: -2, rank: -1), MovementVector(file: -1, rank: -2),
                            MovementVector(file: 1, rank: -2), MovementVector(file: 2, rank: -1)
                        ]
                    }
                }

                Section("Piece library") {
                    Button {
                        editingID = nil
                        customName = "My Piece"
                        customSymbol = "✦"
                        movementKind = .step
                        customVectors = [MovementVector(file: 1, rank: 0)]
                        usesSeparateCaptureVectors = false
                        customCaptureVectors = [MovementVector(file: -1, rank: -1), MovementVector(file: 1, rank: -1)]
                        canCapture = true
                        canMoveToEmpty = true
                        pieceShape = .star
                        pieceColor = .purple
                        mirrorsForBlack = false
                    } label: {
                        Label("Create new piece", systemImage: "plus")
                    }
                    ForEach(board.pieceLibrary) { piece in
                        Button {
                            load(piece)
                        } label: {
                            HStack {
                                PieceToken(definition: piece, size: 30).frame(width: 38, height: 38)
                                VStack(alignment: .leading) {
                                    Text(piece.name).foregroundStyle(.primary)
                                    Text("\(piece.movementKind.rawValue) · \(piece.vectors.count) vectors")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if editingID == piece.id {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue)
                                }
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                board.removePiece(piece)
                                if editingID == piece.id { editingID = nil }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    Button {
                        board.selectedPiece = previewDefinition
                    } label: {
                        Label("Use for spawning", systemImage: "plus.circle")
                    }
                    .disabled(customVectors.allSatisfy { $0.file == 0 && $0.rank == 0 })
                    Button {
                        let definition = previewDefinition
                        board.savePiece(definition)
                        editingID = definition.id
                    } label: {
                        Label("Save piece to library", systemImage: "square.and.arrow.down")
                    }
                    .disabled(customVectors.allSatisfy { $0.file == 0 && $0.rank == 0 })
                }
            }
            .navigationTitle("Piece workshop")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var movementDescription: String {
        switch movementKind {
        case .step: return "Moves once along each vector."
        case .jump: return "Jumps directly to the end of each vector, ignoring pieces in between."
        case .slide: return "Repeats each vector until the board edge or another piece."
        }
    }

    private func load(_ piece: PieceDefinition) {
        editingID = piece.id
        customName = piece.name
        customSymbol = piece.symbol
        movementKind = piece.movementKind
        customVectors = piece.vectors
        usesSeparateCaptureVectors = piece.captureVectors != nil
        customCaptureVectors = piece.captureVectors ?? [MovementVector(file: -1, rank: -1), MovementVector(file: 1, rank: -1)]
        canCapture = piece.canCapture
        canMoveToEmpty = piece.canMoveToEmpty
        pieceShape = piece.shape
        pieceColor = piece.color
        mirrorsForBlack = piece.mirrorsForBlack
        board.selectedPiece = piece
    }
}


private struct PieceToken: View {
    let definition: PieceDefinition
    var size: CGFloat
    var side: PieceSide? = nil

    var body: some View {
        ZStack {
            if definition.shape != .glyph {
                Image(systemName: definition.shape.symbolName)
                    .font(.system(size: size * 0.88, weight: .semibold))
                    .foregroundStyle(definition.color.color)
            }
            Text(definition.symbol)
                .font(.system(size: definition.shape == .glyph ? size : size * 0.42,
                              weight: .semibold))
                .foregroundStyle(definition.shape == .glyph ? definition.color.color : definition.color.foreground)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
        }
        .frame(width: size, height: size)
        .overlay {
            if let side {
                Circle()
                    .stroke(side == .white ? Color.white : Color.black.opacity(0.78),
                            lineWidth: max(1, size * 0.045))
                    .padding(size * 0.035)
            }
        }
        .accessibilityLabel("\(definition.name), \(definition.shape.rawValue), \(side?.rawValue ?? "custom")")
    }
}
