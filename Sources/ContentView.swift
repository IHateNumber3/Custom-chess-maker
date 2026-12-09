import SwiftUI
import UniformTypeIdentifiers
import UIKit
import SwiftSVG

struct LegacyContentView: View {
    @StateObject private var board = BoardModel()
    @State private var selectedTab = 0
    @AppStorage("customChess.language") private var languageCode = "en"

    var body: some View {
        TabView(selection: $selectedTab) {
            BoardScreen(board: board)
                .tabItem { Label("Match", systemImage: "square.grid.3x3") }
                .tag(0)
            PieceWorkshopScreen(board: board)
                .tabItem { Label("Workshop", systemImage: "slider.horizontal.3") }
                .tag(1)
            AppSettingsScreen()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(2)
        }
        .environment(\.locale, Locale(identifier: languageCode))
        .tint(Color(red: 0.506, green: 0.714, blue: 0.294))
        .toolbarBackground(Color(red: 0.09, green: 0.10, blue: 0.09), for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .preferredColorScheme(.dark)
    }
}

struct BoardScreen: View {
    @ObservedObject var board: BoardModel
    @State private var presetName = ""
    @State private var showingBoardSize = false
    @State private var customWidth = 8
    @State private var customHeight = 8

    private let boardLight = Color(red: 0.933, green: 0.933, blue: 0.824)
    private let boardDark = Color(red: 0.463, green: 0.588, blue: 0.337)
    private let page = Color(red: 0.075, green: 0.082, blue: 0.075)
    private let panel = Color(red: 0.145, green: 0.157, blue: 0.145)
    private let accent = Color(red: 0.506, green: 0.714, blue: 0.294)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    statusPanel
                    boardControls
                    chessboard
                    if board.spawnMode {
                        spawnPanel
                    } else {
                        gameHint
                    }
                    gameControls
                    if !board.moveLog.isEmpty { moveHistory }
                    boardActions
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 18)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(page.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $board.pendingPromotion) { request in
                NavigationStack {
                    List(request.options) { option in
                        Button {
                            board.choosePromotion(option)
                        } label: {
                            HStack(spacing: 14) {
                                PieceToken(definition: option, size: 42, side: request.side)
                                    .frame(width: 48, height: 48)
                                Text(LocalizedStringKey(option.name))
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .navigationTitle("Choose promotion")
                    .navigationBarTitleDisplayMode(.inline)
                }
                .interactiveDismissDisabled()
                .presentationDetents([.medium])
            }
            .sheet(isPresented: $showingBoardSize) {
                NavigationStack {
                    Form {
                        Section("Dimensions") {
                            Stepper("Width: \(customWidth)", value: $customWidth, in: 4...20)
                            Stepper("Height: \(customHeight)", value: $customHeight, in: 4...20)
                        }
                        Section {
                            Text("Choose any width and height from 4 to 20 squares.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .navigationTitle("Custom board size")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showingBoardSize = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Apply") {
                                board.setBoardSize(width: customWidth, height: customHeight)
                                showingBoardSize = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private var header: some View {
        HStack(spacing: 11) {
            Image(systemName: "crown.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color(red: 0.88, green: 0.91, blue: 0.78))
                .frame(width: 42, height: 42)
                .background(accent, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text("CUSTOM CHESS")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .tracking(1.6)
                    .foregroundStyle(.white)
                Text("Custom match")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.58))
            }
            Spacer()
            Button {
                board.spawnMode.toggle()
            } label: {
                Label(LocalizedStringKey(board.spawnMode ? "Done" : "Spawn"), systemImage: board.spawnMode ? "checkmark" : "plus")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 13)
                    .frame(height: 40)
                    .background(accent, in: Capsule())
            }
            .disabled(board.chainCaptureSquare != nil)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(panel, in: RoundedRectangle(cornerRadius: 17))
    }

    private var statusPanel: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(board.gameStatus.contains("Checkmate") || board.gameStatus == "Stalemate" ? Color.orange : accent)
                .frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey(board.gameStatus + " · Choose a piece"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
            }
            Spacer()
            Text("\(board.boardWidth) × \(board.boardHeight)")
                .font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(Color(red: 0.80, green: 0.88, blue: 0.71))
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.07), in: Capsule())
        }
        .padding(13)
        .background(panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private var boardControls: some View {
        HStack(spacing: 8) {
            Button {
                customWidth = board.boardWidth
                customHeight = board.boardHeight
                showingBoardSize = true
            } label: {
                Label("Board size", systemImage: "square.grid.3x3")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 39)
                    .background(panel, in: RoundedRectangle(cornerRadius: 11))
            }
            Menu {
                if board.savedBoards.isEmpty {
                    Text("No saved boards")
                } else {
                    ForEach(board.savedBoards) { preset in
                        Button(preset.name) { board.loadBoard(preset) }
                    }
                    Menu("Delete saved board") {
                        ForEach(board.savedBoards) { preset in
                            Button(preset.name, role: .destructive) { board.deleteBoard(preset) }
                        }
                    }
                }
            } label: {
                Label("Boards", systemImage: "folder")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 39)
                    .background(panel, in: RoundedRectangle(cornerRadius: 11))
            }
        }
    }

    private var chessboard: some View {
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
                                    (rank + file).isMultiple(of: 2) ? boardLight : boardDark
                                    if board.specialAbilityTargets.contains(index) {
                                        Circle()
                                            .stroke(Color.orange, lineWidth: max(2, cellSize * 0.055))
                                            .background(Circle().fill(Color.orange.opacity(0.20)))
                                            .frame(width: cellSize * 0.62, height: cellSize * 0.62)
                                    } else if board.legalTargets.contains(index) {
                                        Circle()
                                            .fill(Color.black.opacity(0.23))
                                            .frame(width: cellSize * 0.23, height: cellSize * 0.23)
                                    }
                                    if board.selectedSquare == index {
                                        Color(red: 0.94, green: 0.82, blue: 0.30).opacity(0.55)
                                    }
                                    if let piece = board.squares[index] {
                                        PieceToken(definition: piece.definition, size: cellSize * 0.82, side: piece.side)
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
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
        .aspectRatio(CGFloat(board.boardWidth) / CGFloat(board.boardHeight), contentMode: .fit)
        .padding(8)
        .background(Color(red: 0.055, green: 0.06, blue: 0.055), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.07), lineWidth: 1))
        .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 8)
    }

    private var spawnPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Piece placement")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
            Picker("Side", selection: $board.spawnSide) {
                ForEach(PieceSide.allCases) { side in
                    Text(LocalizedStringKey(side.rawValue)).tag(side)
                }
            }
            .pickerStyle(.segmented)
            Menu {
                Section("Standard pieces") {
                    ForEach(BoardModel.standardSpawnPieces) { piece in
                        Button {
                            board.selectedPiece = piece
                        } label: {
                            HStack {
                                Text(piece.symbol)
                                Text(LocalizedStringKey(piece.name))
                            }
                        }
                    }
                }
                Section("Custom pieces") {
                    ForEach(board.pieceLibrary) { piece in
                        Button { board.selectedPiece = piece } label: {
                            (Text(piece.symbol + "  ") + Text(LocalizedStringKey(piece.name)))
                        }
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    PieceToken(definition: board.selectedPiece, size: 32, side: board.spawnSide)
                        .frame(width: 38, height: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Spawn piece").font(.caption).foregroundStyle(.white.opacity(0.55))
                        if BoardModel.standardSpawnPieces.contains(where: { $0.id == board.selectedPiece.id }) {
                            Text(LocalizedStringKey(board.selectedPiece.name)).font(.headline)
                        } else {
                            Text(LocalizedStringKey(board.selectedPiece.name)).font(.headline)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.down").foregroundStyle(.white.opacity(0.55))
                }
                .padding(10)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            }
            Text("Tap an empty square to place the selected piece. Tap an occupied square to remove it.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(14)
        .background(panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private var gameHint: some View {
        Text("King safety is enforced; checkmate and stalemate end the match. Pawns can double-step and promote to a Queen.")
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.48))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 3)
    }

    private var gameControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    board.undoMove()
                } label: {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(panel, in: RoundedRectangle(cornerRadius: 11))
                }
                .disabled(!board.canUndo)
                Button {
                    board.resetBoard()
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(panel, in: RoundedRectangle(cornerRadius: 11))
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            HStack {
                Label("Captured by White: \(board.capturedByWhite.count)", systemImage: "circle.fill")
                    .foregroundStyle(Color(red: 0.91, green: 0.90, blue: 0.82))
                Spacer()
                Label("Captured by Black: \(board.capturedByBlack.count)", systemImage: "circle.fill")
                    .foregroundStyle(Color(red: 0.68, green: 0.70, blue: 0.72))
            }
            .font(.system(size: 10, weight: .medium))
        }
    }

    private var moveHistory: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Move history")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(board.moveLog.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.45))
            }
            ForEach(Array(board.moveLog.suffix(5).enumerated()), id: \.offset) { _, move in
                Text(move)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(13)
        .background(panel, in: RoundedRectangle(cornerRadius: 13))
    }

    private var boardActions: some View {
        HStack {
            TextField("Board name", text: $presetName)
                .font(.system(size: 12))
                .padding(.horizontal, 10)
                .frame(height: 38)
                .background(panel, in: RoundedRectangle(cornerRadius: 9))
            Button {
                board.saveCurrentBoard(named: presetName)
            } label: {
                Image(systemName: "square.and.arrow.down")
                    .frame(width: 40, height: 38)
                    .background(accent, in: RoundedRectangle(cornerRadius: 9))
                    .foregroundStyle(.white)
            }
            .disabled(presetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button("Clear board", role: .destructive) {
                board.clearBoard()
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Color(red: 1.0, green: 0.48, blue: 0.42))
        }
    }
}

struct AppSettingsScreen: View {
    @AppStorage("customChess.language") private var languageCode = "en"

    var body: some View {
        NavigationStack {
            Form {
                Section("Language") {
                    Picker("App language", selection: $languageCode) {
                        Text("English").tag("en")
                        Text("Українська").tag("uk")
                        Text("Русский").tag("ru")
                    }
                    .pickerStyle(.inline)
                }
                Section("About") {
                    Label("Custom Chess Maker", systemImage: "square.grid.3x3.fill")
                    Text("Your language choice is saved on this device.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .listRowBackground(Color(red: 0.145, green: 0.157, blue: 0.145))
            .background(Color(red: 0.075, green: 0.082, blue: 0.075).ignoresSafeArea())
            .tint(Color(red: 0.506, green: 0.714, blue: 0.294))
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct PieceWorkshopScreen: View {
    @ObservedObject var board: BoardModel
    @State private var customName = ""
    @State private var customSymbol = "✦"
    @State private var movementKind: MovementKind = .step
    @State private var customVectors = [MovementVector(file: 1, rank: 0)]
    @State private var usesSeparateCaptureVectors = false
    @State private var customCaptureVectors = [MovementVector(file: -1, rank: -1), MovementVector(file: 1, rank: -1)]
    @State private var customPromotionTargets: [String] = []
    @State private var canCapture = true
    @State private var canMoveToEmpty = true
    @State private var usesCheckersCapture = false
    @State private var allowsChainCapture = false
    @State private var pieceShape: PieceShape = .star
    @State private var pieceColor: PieceColor = .purple
    @State private var colorMode = "HSL"
    @State private var hue = 275.0
    @State private var saturation = 0.42
    @State private var lightness = 0.52
    @State private var red = 0.49
    @State private var green = 0.38
    @State private var blue = 0.68
    @State private var alpha = 1.0
    @State private var artworkBase64: String?
    @State private var artworkMimeType: String?
    @State private var showsOutline = false
    @State private var usesTeamColor = false
    @State private var usesCustomTeamColor = false
    @State private var teamWhiteColor = Color(red: 0.96, green: 0.95, blue: 0.91)
    @State private var teamBlackColor = Color(red: 0.20, green: 0.22, blue: 0.25)
    @State private var isImportingArtwork = false
    @State private var artworkImportError: String?
    @State private var mirrorsForBlack = false
    @State private var mirrorsXForBlack = false
    @State private var maxDistance = 0
    @State private var editingID: UUID?
    @State private var selectedMovementVectorIndex: Int? = 0
    @State private var selectedCaptureVectorIndex: Int? = 0
    @State private var specialAttackBlocks: [SpecialAttackBlock] = []
    @State private var isRoyalTarget = false
    @State private var canCastle = false
    @State private var firstSpecialMovesEnabled = false
    @State private var firstSpecialMoves: [MovementVector] = []
    @State private var selectedFirstSpecialMoveIndex: Int? = 0
    @State private var movementGridRange = 3
    @State private var captureGridRange = 3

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
                        mirrorsForBlack: mirrorsForBlack,
                        mirrorsXForBlack: mirrorsXForBlack,
                        maxDistance: maxDistance,
                        customColorHex: currentColorHex,
                        artworkBase64: artworkBase64,
                        artworkMimeType: artworkMimeType,
                        showsOutline: showsOutline,
                        usesTeamColor: usesTeamColor,
                        usesCustomTeamColor: usesCustomTeamColor,
                        customTeamColorHex: usesCustomTeamColor ? currentColorHex : nil,
                        promotionTargets: customPromotionTargets,
                        usesCheckersCapture: usesCheckersCapture,
                        allowsChainCapture: allowsChainCapture,
                        customTeamWhiteColorHex: usesCustomTeamColor ? colorHex(teamWhiteColor) : nil,
                        customTeamBlackColorHex: usesCustomTeamColor ? colorHex(teamBlackColor) : nil,
                        specialAttackBlocks: specialAttackBlocks,
                        isRoyalTarget: isRoyalTarget,
                        canCastle: canCastle,
                        firstSpecialMovesEnabled: firstSpecialMovesEnabled,
                        firstSpecialMoves: firstSpecialMoves)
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
                            (customName.isEmpty ? Text("My Piece") : Text(verbatim: customName)).font(.headline)
                            (Text("Piece preview details: ") + Text(LocalizedStringKey(movementKind.rawValue)) + Text(" · Vectors: \(customVectors.count) · Range: \(maxDistance == 0 ? "∞" : String(maxDistance))"))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Appearance") {
                    TextField("Piece name", text: $customName)
                    TextField("Symbol (text character)", text: $customSymbol)
                    Toggle("Important piece (must be checkmated)", isOn: $isRoyalTarget)
                    Toggle("Can participate in castling", isOn: $canCastle)
                    Text("Enable this for a custom royal piece or a custom rook that may take part in castling.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("This piece cannot be captured. The opponent must checkmate it, just like a king.")
                        .font(.caption).foregroundStyle(.secondary)
                    Picker("Shape", selection: $pieceShape) {
                        ForEach(PieceShape.allCases) { shape in
                            Text(LocalizedStringKey(shape.rawValue)).tag(shape)
                        }
                    }
                    Picker("Preset color", selection: $pieceColor) {
                        ForEach(PieceColor.allCases) { color in Text(LocalizedStringKey(color.rawValue)).tag(color) }
                    }
                    Picker("Color format", selection: $colorMode) {
                        Text("HSL").tag("HSL")
                        Text("RGBA").tag("RGBA")
                    }.pickerStyle(.segmented)
                    if colorMode == "HSL" {
                        colorSlider("Hue", value: $hue, range: 0...360)
                        colorSlider("Saturation", value: $saturation, range: 0...1)
                        colorSlider("Lightness", value: $lightness, range: 0...1)
                    } else {
                        colorSlider("Red", value: $red, range: 0...1)
                        colorSlider("Green", value: $green, range: 0...1)
                        colorSlider("Blue", value: $blue, range: 0...1)
                    }
                    colorSlider("Alpha", value: $alpha, range: 0...1)
                    RoundedRectangle(cornerRadius: 8).fill(currentColor).frame(height: 28)
                    Text(currentColorHex).font(.caption.monospaced()).foregroundStyle(.secondary)
                    Toggle("Обводка", isOn: $showsOutline)
                    Toggle("Цвет команды", isOn: $usesTeamColor)
                    if usesTeamColor {
                        Picker("Цвет команды", selection: $usesCustomTeamColor) {
                            Text("По умолчанию").tag(false)
                            Text("Кастомный").tag(true)
                        }
                        .pickerStyle(.segmented)
                        if usesCustomTeamColor {
                            ColorPicker("White team color", selection: $teamWhiteColor, supportsOpacity: true)
                            ColorPicker("Black team color", selection: $teamBlackColor, supportsOpacity: true)
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 7).fill(teamWhiteColor).frame(height: 28)
                                RoundedRectangle(cornerRadius: 7).fill(teamBlackColor).frame(height: 28)
                            }
                            Text("Choose a separate color for each side.")
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("White uses ivory; Black uses graphite.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Button { isImportingArtwork = true } label: {
                        Label(artworkBase64 == nil ? "Import PNG / SVG" : "Replace custom image", systemImage: "photo")
                    }
                    if artworkBase64 != nil {
                        Button("Remove custom image", role: .destructive) {
                            artworkBase64 = nil
                            artworkMimeType = nil
                        }
                    }
                }

                Section {
                    Picker("Default move type", selection: $movementKind) {
                        ForEach(MovementKind.allCases) { kind in Text(LocalizedStringKey(kind.rawValue)).tag(kind) }
                    }
                    Text(LocalizedStringKey(movementDescription))
                        .font(.footnote).foregroundStyle(.secondary)
                    Toggle("Can capture enemy pieces", isOn: $canCapture)
                    Toggle("Can move to empty squares", isOn: $canMoveToEmpty)
                    Toggle("Capture by jumping over an enemy", isOn: $usesCheckersCapture)
                    Toggle("Allow chained captures", isOn: $allowsChainCapture)
                    Text("Jump capture and chain capture are separate rules. Chain capture continues only after a successful jump capture.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Use separate capture vectors", isOn: $usesSeparateCaptureVectors)
                    Toggle("Mirror Y direction for Black", isOn: $mirrorsForBlack)
                    Toggle("Mirror X direction for Black", isOn: $mirrorsXForBlack)
                    Stepper(maxDistance == 0 ? "Slide range: unlimited" : "Slide range: \(maxDistance) squares",
                            value: $maxDistance, in: 0...20)
                    Text("0 = continue until blocked. 1–20 = stop after that many squares.")
                        .font(.caption).foregroundStyle(.secondary)
                } header: {
                    Text("Movement rules")
                }


                Section("First special moves") {
                    Toggle("Enable first special moves", isOn: $firstSpecialMovesEnabled)
                    Text("Each listed move can be used once by each piece, then disappears for that piece. Regular movement stays available.")
                        .font(.caption).foregroundStyle(.secondary)
                    if firstSpecialMovesEnabled {
                        ForEach(firstSpecialMoves.indices, id: \.self) { index in
                            HStack {
                                Button {
                                    selectedFirstSpecialMoveIndex = index
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Special move \(index + 1)").font(.headline)
                                        Text("X: \(firstSpecialMoves[index].file)   Y: \(-firstSpecialMoves[index].rank) · \((firstSpecialMoves[index].movementKind ?? movementKind).rawValue)")
                                            .font(.caption.monospaced()).foregroundStyle(.secondary)
                                    }.frame(maxWidth: .infinity, alignment: .leading)
                                }.buttonStyle(.plain)
                                if selectedFirstSpecialMoveIndex == index {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue)
                                }
                                Button(role: .destructive) {
                                    firstSpecialMoves.remove(at: index)
                                    selectedFirstSpecialMoveIndex = firstSpecialMoves.isEmpty ? nil : min(index, firstSpecialMoves.count - 1)
                                } label: { Image(systemName: "trash") }.buttonStyle(.borderless)
                            }
                        }
                        Button {
                            firstSpecialMoves.append(MovementVector(file: 2, rank: 1, movementKind: .jump))
                            selectedFirstSpecialMoveIndex = firstSpecialMoves.count - 1
                        } label: {
                            Label("Add first special move", systemImage: "plus.circle")
                        }
                        if let index = selectedFirstSpecialMoveIndex, firstSpecialMoves.indices.contains(index) {
                            Divider()
                            Text("Special move settings \(index + 1)").font(.subheadline.weight(.semibold))
                            Stepper("X: \(firstSpecialMoves[index].file)", value: $firstSpecialMoves[index].file, in: -20...20)
                            Stepper("Y: \(-firstSpecialMoves[index].rank)", value: Binding(
                                get: { -firstSpecialMoves[index].rank },
                                set: { firstSpecialMoves[index].rank = -$0 }
                            ), in: -20...20)
                            Picker("Move type", selection: Binding<MovementKind?>(
                                get: { firstSpecialMoves[index].movementKind },
                                set: { firstSpecialMoves[index].movementKind = $0 }
                            )) {
                                Text("Use piece default").tag(nil as MovementKind?)
                                ForEach(MovementKind.allCases) { kind in
                                    Text(LocalizedStringKey(kind.rawValue)).tag(Optional(kind))
                                }
                            }
                            if (firstSpecialMoves[index].movementKind ?? movementKind) == .slide {
                                Stepper("Special move range: \(firstSpecialMoves[index].maxDistance ?? maxDistance)",
                                        value: Binding(
                                            get: { firstSpecialMoves[index].maxDistance ?? maxDistance },
                                            set: { firstSpecialMoves[index].maxDistance = $0 }
                                        ), in: 0...20)
                            }
                        }
                    }
                }

                Section("Visual movement editor") {
                    Text("Tap a direction around the center. The vector list below remains unlimited; use its settings for long ranges and per-vector rules.")
                        .font(.caption).foregroundStyle(.secondary)
                    VectorDirectionGrid(vectors: $customVectors, range: movementGridRange)
                    Stepper("Vector distance: \(movementGridRange)", value: $movementGridRange, in: 1...20)
                }

                Section {
                    if customVectors.isEmpty {
                        Text("Add at least one vector. (0, 0) is not a valid move.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    ForEach(customVectors.indices, id: \.self) { index in
                        HStack(spacing: 12) {
                            Button {
                                selectedMovementVectorIndex = index
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Ход \(index + 1)").font(.headline)
                                    Text("X: \(customVectors[index].file)   Y: \(-customVectors[index].rank)")
                                        .font(.subheadline.monospacedDigit())
                                    (Text("Type: ") + Text(LocalizedStringKey((customVectors[index].movementKind ?? movementKind).rawValue)))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if selectedMovementVectorIndex == index {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue)
                            }
                            Button(role: .destructive) {
                                customVectors.remove(at: index)
                                if customVectors.isEmpty { selectedMovementVectorIndex = nil }
                                else { selectedMovementVectorIndex = min(index, customVectors.count - 1) }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    Button {
                        customVectors.append(MovementVector(file: 1, rank: 0))
                        selectedMovementVectorIndex = customVectors.count - 1
                    } label: {
                        Label("Добавить ход", systemImage: "plus.circle")
                    }
                } header: {
                    Text("Список ходов")
                } footer: {
                    Text("Нажми на ход, чтобы открыть его индивидуальные настройки.")
                }

                if let index = selectedMovementVectorIndex, customVectors.indices.contains(index) {
                    Section("Настройки хода \(index + 1)") {
                        Stepper("X: \(customVectors[index].file)",
                                value: $customVectors[index].file, in: -11...11)
                        Stepper("Y: \(-customVectors[index].rank)",
                                value: Binding(
                                    get: { -customVectors[index].rank },
                                    set: { customVectors[index].rank = -$0 }
                                ), in: -11...11)
                        Picker("Тип хода", selection: Binding<MovementKind?>(
                            get: { customVectors[index].movementKind },
                            set: { customVectors[index].movementKind = $0 }
                        )) {
                            Text("По умолчанию фигуры").tag(nil as MovementKind?)
                            ForEach(MovementKind.allCases) { kind in Text(LocalizedStringKey(kind.rawValue)).tag(Optional(kind)) }
                        }
                        if (customVectors[index].movementKind ?? movementKind) == .slide {
                            Toggle("Своя дальность для этого хода", isOn: Binding(
                                get: { customVectors[index].maxDistance != nil },
                                set: { customVectors[index].maxDistance = $0 ? maxDistance : nil }
                            ))
                            if customVectors[index].maxDistance != nil {
                                Stepper(customVectors[index].maxDistance == 0 ? "Дальность: без ограничений" : "Дальность: \(customVectors[index].maxDistance!)",
                                        value: Binding(
                                            get: { customVectors[index].maxDistance ?? 0 },
                                            set: { customVectors[index].maxDistance = $0 }
                                        ), in: 0...20)
                                Text("0 — пока путь свободен; 1–20 — максимальное число повторений этого вектора.")
                                    .font(.caption).foregroundStyle(.secondary)
                            } else {
                                Text(LocalizedStringKey(maxDistance == 0 ? "Uses the piece’s shared range: unlimited" : "Uses the piece’s shared range: \(maxDistance)"))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                if usesSeparateCaptureVectors {
                    Section("Visual capture editor") {
                        Text("Capture directions are independent from ordinary movement.")
                            .font(.caption).foregroundStyle(.secondary)
                        VectorDirectionGrid(vectors: $customCaptureVectors, range: captureGridRange)
                        Stepper("Capture vector distance: \(captureGridRange)", value: $captureGridRange, in: 1...20)
                    }

                    Section {
                        if customCaptureVectors.isEmpty {
                            Text("Add at least one capture vector.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        ForEach(customCaptureVectors.indices, id: \.self) { index in
                            HStack(spacing: 12) {
                                Button {
                                    selectedCaptureVectorIndex = index
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Взятие \(index + 1)").font(.headline)
                                        Text("X: \(customCaptureVectors[index].file)   Y: \(-customCaptureVectors[index].rank)")
                                            .font(.subheadline.monospacedDigit())
                                        (Text("Type: ") + Text(LocalizedStringKey((customCaptureVectors[index].movementKind ?? movementKind).rawValue)))
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                if selectedCaptureVectorIndex == index {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue)
                                }
                                Button(role: .destructive) {
                                    customCaptureVectors.remove(at: index)
                                    if customCaptureVectors.isEmpty { selectedCaptureVectorIndex = nil }
                                    else { selectedCaptureVectorIndex = min(index, customCaptureVectors.count - 1) }
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                        Button {
                            customCaptureVectors.append(MovementVector(file: 1, rank: 1))
                            selectedCaptureVectorIndex = customCaptureVectors.count - 1
                        } label: {
                            Label("Добавить ход взятия", systemImage: "plus.circle")
                        }
                    } header: {
                        Text("Список ходов взятия")
                    } footer: {
                        Text("Выбери ход взятия, чтобы изменить только его параметры.")
                    }

                    if let index = selectedCaptureVectorIndex, customCaptureVectors.indices.contains(index) {
                        Section("Настройки взятия \(index + 1)") {
                            Stepper("X: \(customCaptureVectors[index].file)",
                                    value: $customCaptureVectors[index].file, in: -11...11)
                            Stepper("Y: \(-customCaptureVectors[index].rank)",
                                    value: Binding(
                                        get: { -customCaptureVectors[index].rank },
                                        set: { customCaptureVectors[index].rank = -$0 }
                                    ), in: -11...11)
                            Picker("Тип хода", selection: Binding<MovementKind?>(
                                get: { customCaptureVectors[index].movementKind },
                                set: { customCaptureVectors[index].movementKind = $0 }
                            )) {
                                Text("По умолчанию фигуры").tag(nil as MovementKind?)
                                ForEach(MovementKind.allCases) { kind in Text(LocalizedStringKey(kind.rawValue)).tag(Optional(kind)) }
                            }
                            if (customCaptureVectors[index].movementKind ?? movementKind) == .slide {
                                Toggle("Своя дальность для этого хода", isOn: Binding(
                                    get: { customCaptureVectors[index].maxDistance != nil },
                                    set: { customCaptureVectors[index].maxDistance = $0 ? maxDistance : nil }
                                ))
                                if customCaptureVectors[index].maxDistance != nil {
                                    Stepper(customCaptureVectors[index].maxDistance == 0 ? "Дальность: без ограничений" : "Дальность: \(customCaptureVectors[index].maxDistance!)",
                                            value: Binding(
                                                get: { customCaptureVectors[index].maxDistance ?? 0 },
                                                set: { customCaptureVectors[index].maxDistance = $0 }
                                            ), in: 0...20)
                                } else {
                                    Text("Uses the piece’s shared range.")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section {
                    Toggle("Promote to Knight", isOn: promotionBinding("standard:knight"))
                    Toggle("Promote to Rook", isOn: promotionBinding("standard:rook"))
                    Toggle("Promote to Queen", isOn: promotionBinding("standard:queen"))
                    Toggle("Promote to Bishop", isOn: promotionBinding("standard:bishop"))
                    ForEach(board.pieceLibrary.filter { $0.id != editingID }) { piece in
                        Toggle("Promote to: \(piece.name)", isOn: promotionBinding("custom:\(piece.id.uuidString)"))
                    }
                } header: {
                    Text("Promotion options")
                } footer: {
                    Text("When this custom piece reaches the last rank, the player can choose one of the enabled forms.")
                }

                Section("Special ability · block builder") {
                    Text("Build a sequence: event → target → conditions → actions. Add several actions and reorder them to create combinations.")
                        .font(.caption).foregroundStyle(.secondary)

                    ForEach(specialAttackBlocks.indices, id: \.self) { index in
                        VStack(alignment: .leading, spacing: 9) {
                            HStack(spacing: 9) {
                                Image(systemName: specialAttackBlocks[index].kind.symbol)
                                    .font(.headline)
                                    .foregroundStyle(blockColor(specialAttackBlocks[index].kind))
                                    .frame(width: 28, height: 28)
                                    .background(blockColor(specialAttackBlocks[index].kind).opacity(0.13), in: RoundedRectangle(cornerRadius: 8))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(LocalizedStringKey(specialAttackBlocks[index].kind.title))
                                        .font(.subheadline.weight(.semibold))
                                    Text("BLOCK \(index + 1)")
                                        .font(.system(size: 9, weight: .bold, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    specialAttackBlocks.remove(at: index)
                                } label: { Image(systemName: "trash") }
                                    .buttonStyle(.borderless)
                            }

                            if specialAttackBlocks[index].kind == .target {
                                Picker("Target", selection: $specialAttackBlocks[index].targetMode) {
                                    ForEach(SpecialAttackTargetMode.allCases) { mode in
                                        Text(LocalizedStringKey(mode.rawValue)).tag(mode)
                                    }
                                }
                                Stepper("Search radius: \(specialAttackBlocks[index].range)", value: $specialAttackBlocks[index].range, in: 1...20)
                            }

                            if specialAttackBlocks[index].kind == .condition {
                                Picker("Condition", selection: $specialAttackBlocks[index].condition) {
                                    ForEach(SpecialAttackCondition.allCases) { condition in
                                        Text(LocalizedStringKey(condition.rawValue)).tag(condition)
                                    }
                                }
                                Stepper("Check radius: \(specialAttackBlocks[index].range)", value: $specialAttackBlocks[index].range, in: 1...20)
                            }

                            if specialAttackBlocks[index].kind == .effect {
                                Picker("Action", selection: $specialAttackBlocks[index].effect) {
                                    ForEach(SpecialAttackEffect.allCases) { effect in
                                        Text(LocalizedStringKey(effect.rawValue)).tag(effect)
                                    }
                                }
                                if specialAttackBlocks[index].effect == .burstCapture {
                                    Stepper("Burst radius: \(specialAttackBlocks[index].range)", value: $specialAttackBlocks[index].range, in: 1...20)
                                }
                            }

                            HStack {
                                Button { if index > 0 { specialAttackBlocks.swapAt(index, index - 1) } } label: {
                                    Label("Move up", systemImage: "arrow.up")
                                }.disabled(index == 0)
                                Button { if index + 1 < specialAttackBlocks.count { specialAttackBlocks.swapAt(index, index + 1) } } label: {
                                    Label("Move down", systemImage: "arrow.down")
                                }.disabled(index + 1 >= specialAttackBlocks.count)
                                Spacer()
                            }
                            .buttonStyle(.borderless)
                            .font(.caption)
                        }
                        .padding(11)
                        .background(blockColor(specialAttackBlocks[index].kind).opacity(0.075), in: RoundedRectangle(cornerRadius: 13))
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(blockColor(specialAttackBlocks[index].kind).opacity(0.22), lineWidth: 1))
                    }

                    Menu {
                        ForEach(SpecialAttackBlockKind.allCases) { kind in
                            Button {
                                appendAbilityBlock(kind)
                            } label: {
                                Label(LocalizedStringKey(kind.title), systemImage: kind.symbol)
                            }
                            .disabled((kind == .event || kind == .target || kind == .finish) &&
                                      specialAttackBlocks.contains(where: { $0.kind == kind }))
                        }
                    } label: {
                        Label("Add logic block", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.semibold))
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("STARTER ABILITIES").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                        Button("Shockwave") {
                            specialAttackBlocks = [
                                SpecialAttackBlock(kind: .event),
                                SpecialAttackBlock(kind: .target, range: 3, targetMode: .allEnemies),
                                SpecialAttackBlock(kind: .condition, range: 3, condition: .enemyInRange),
                                SpecialAttackBlock(kind: .effect, effect: .burstCapture, range: 1),
                                SpecialAttackBlock(kind: .finish)
                            ]
                        }
                        Button("Gravity pull") {
                            specialAttackBlocks = [
                                SpecialAttackBlock(kind: .event),
                                SpecialAttackBlock(kind: .target, range: 5, targetMode: .nearestEnemy),
                                SpecialAttackBlock(kind: .condition, range: 5, condition: .targetIsEnemy),
                                SpecialAttackBlock(kind: .effect, effect: .pull),
                                SpecialAttackBlock(kind: .effect, effect: .cloneSelf),
                                SpecialAttackBlock(kind: .finish)
                            ]
                        }
                        Button("Mirror step") {
                            specialAttackBlocks = [
                                SpecialAttackBlock(kind: .event),
                                SpecialAttackBlock(kind: .target, range: 4, targetMode: .nearestEnemy),
                                SpecialAttackBlock(kind: .effect, effect: .leapBehind),
                                SpecialAttackBlock(kind: .effect, effect: .push),
                                SpecialAttackBlock(kind: .finish)
                            ]
                        }
                        Button("Clone") {
                            specialAttackBlocks = [
                                SpecialAttackBlock(kind: .event),
                                SpecialAttackBlock(kind: .target, range: 3, targetMode: .nearestEmptySquare),
                                SpecialAttackBlock(kind: .effect, effect: .cloneSelf),
                                SpecialAttackBlock(kind: .finish)
                            ]
                        }
                    }
                    if specialAttackBlocks.isEmpty {
                        Text("No ability yet. Add blocks to build one.")
                            .font(.caption).foregroundStyle(.secondary)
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
                        customName = ""
                        customSymbol = "✦"
                        movementKind = .step
                        customVectors = [MovementVector(file: 1, rank: 0)]
                        usesSeparateCaptureVectors = false
                        customCaptureVectors = [MovementVector(file: -1, rank: -1), MovementVector(file: 1, rank: -1)]
                        canCapture = true
                        canMoveToEmpty = true
                        usesCheckersCapture = false
                        allowsChainCapture = false
                        pieceShape = .star
                        pieceColor = .purple
                        colorMode = "HSL"
                        hue = 275; saturation = 0.42; lightness = 0.52; alpha = 1
                        red = 0.49; green = 0.38; blue = 0.68
                        artworkBase64 = nil
                        artworkMimeType = nil
                        showsOutline = false
                        usesTeamColor = false
                        usesCustomTeamColor = false
                        teamWhiteColor = Color(red: 0.96, green: 0.95, blue: 0.91)
                        teamBlackColor = Color(red: 0.20, green: 0.22, blue: 0.25)
                        mirrorsForBlack = false
                        mirrorsXForBlack = false
                        maxDistance = 0
                        customPromotionTargets = []
                        specialAttackBlocks = []
                        isRoyalTarget = false
                        canCastle = false
                        firstSpecialMovesEnabled = false
                        firstSpecialMoves = []
                        selectedFirstSpecialMoveIndex = 0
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
                                    Text(LocalizedStringKey(piece.name)).foregroundStyle(.primary)
                                    (Text("Piece movement details: ") + Text(LocalizedStringKey(piece.movementKind.rawValue)) + Text(" · \(piece.vectors.count) vectors"))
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
            .sheet(isPresented: $isImportingArtwork) {
                ArtworkDocumentPicker { url in
                    importArtwork(from: url)
                }
                .ignoresSafeArea()
            }
            .alert("Could not import image", isPresented: Binding(
                get: { artworkImportError != nil },
                set: { if !$0 { artworkImportError = nil } }
            )) {
                Button("OK", role: .cancel) { artworkImportError = nil }
            } message: {
                Text(artworkImportError ?? "Unknown import error.")
            }
            .scrollContentBackground(.hidden)
            .listRowBackground(Color(red: 0.145, green: 0.157, blue: 0.145))
            .background(Color(red: 0.075, green: 0.082, blue: 0.075).ignoresSafeArea())
            .tint(Color(red: 0.506, green: 0.714, blue: 0.294))
            .navigationTitle("Piece workshop")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func importArtwork(from url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        do {
            let coordinator = NSFileCoordinator(filePresenter: nil)
            var coordinationError: NSError?
            var readError: Error?
            var importedData: Data?
            coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { readableURL in
                do {
                    importedData = try Data(contentsOf: readableURL, options: .mappedIfSafe)
                } catch {
                    readError = error
                }
            }
            if let coordinationError { throw coordinationError }
            if let readError { throw readError }
            guard let data = importedData, !data.isEmpty else {
                throw NSError(domain: "CustomChess.ArtworkImport", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "The selected file is empty or could not be read."])
            }
            guard data.count <= 8 * 1024 * 1024 else {
                throw NSError(domain: "CustomChess.ArtworkImport", code: 2,
                              userInfo: [NSLocalizedDescriptionKey: "The image must be 8 MB or smaller."])
            }

            let fileExtension = url.pathExtension.lowercased()
            let mimeType: String
            if fileExtension == "svg" {
                guard let source = String(data: data, encoding: .utf8),
                      source.range(of: "<svg", options: .caseInsensitive) != nil else {
                    throw NSError(domain: "CustomChess.ArtworkImport", code: 3,
                                  userInfo: [NSLocalizedDescriptionKey: "This file does not contain valid SVG markup."])
                }
                mimeType = "image/svg+xml"
            } else if fileExtension == "png" || UIImage(data: data) != nil {
                guard UIImage(data: data) != nil else {
                    throw NSError(domain: "CustomChess.ArtworkImport", code: 4,
                                  userInfo: [NSLocalizedDescriptionKey: "The selected PNG image could not be decoded."])
                }
                mimeType = "image/png"
            } else {
                throw NSError(domain: "CustomChess.ArtworkImport", code: 5,
                              userInfo: [NSLocalizedDescriptionKey: "Choose a PNG or SVG file."])
            }

            artworkBase64 = data.base64EncodedString()
            artworkMimeType = mimeType
            artworkImportError = nil
        } catch {
            artworkImportError = error.localizedDescription
        }
    }

    private func appendAbilityBlock(_ kind: SpecialAttackBlockKind) {
        if specialAttackBlocks.isEmpty && kind != .event {
            specialAttackBlocks.append(SpecialAttackBlock(kind: .event))
        }
        if kind == .effect && !specialAttackBlocks.contains(where: { $0.kind == .target }) {
            specialAttackBlocks.append(SpecialAttackBlock(kind: .target))
        }
        specialAttackBlocks.append(SpecialAttackBlock(kind: kind))
    }

    private func blockColor(_ kind: SpecialAttackBlockKind) -> Color {
        switch kind {
        case .event: return .purple
        case .condition: return .orange
        case .target: return .blue
        case .effect: return .green
        case .finish: return .secondary
        }
    }

    private var currentColor: Color {
        if colorMode == "HSL" {
            let h = hue / 360
            let c = (1 - abs(2 * lightness - 1)) * saturation
            let x = c * (1 - abs((h * 6).truncatingRemainder(dividingBy: 2) - 1))
            let m = lightness - c / 2
            let rgb: (Double, Double, Double)
            switch Int(h * 6) % 6 {
            case 0: rgb = (c, x, 0)
            case 1: rgb = (x, c, 0)
            case 2: rgb = (0, c, x)
            case 3: rgb = (0, x, c)
            case 4: rgb = (x, 0, c)
            default: rgb = (c, 0, x)
            }
            return Color(red: rgb.0 + m, green: rgb.1 + m, blue: rgb.2 + m, opacity: alpha)
        }
        return Color(red: red, green: green, blue: blue, opacity: alpha)
    }

    private var currentColorHex: String {
        let ui = UIColor(currentColor)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255), Int(a * 255))
    }

    private func colorHex(_ color: Color) -> String {
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255), Int(a * 255))
    }

    private func colorSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(LocalizedStringKey(title))
                Spacer()
                Text(String(format: "%.2f", value.wrappedValue)).monospacedDigit().foregroundStyle(.secondary)
            }.font(.caption)
            Slider(value: value, in: range)
        }
    }

    private var movementDescription: String {
        switch movementKind {
        case .step: return "Moves once along each vector."
        case .jump: return "Jumps directly to the end of each vector, ignoring pieces in between."
        case .slide: return "Repeats each vector until the board edge or another piece."
        }
    }

    private func promotionBinding(_ target: String) -> Binding<Bool> {
        Binding(
            get: { customPromotionTargets.contains(target) },
            set: { enabled in
                if enabled {
                    if !customPromotionTargets.contains(target) { customPromotionTargets.append(target) }
                } else {
                    customPromotionTargets.removeAll { $0 == target }
                }
            }
        )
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
        usesCheckersCapture = piece.usesCheckersCapture
        allowsChainCapture = piece.allowsChainCapture
        pieceShape = piece.shape
        pieceColor = piece.color
        mirrorsForBlack = piece.mirrorsForBlack
        mirrorsXForBlack = piece.mirrorsXForBlack
        maxDistance = piece.maxDistance
        customPromotionTargets = piece.promotionTargets
        specialAttackBlocks = piece.specialAttackBlocks
        isRoyalTarget = piece.isRoyalTarget
        canCastle = piece.canCastle
        firstSpecialMovesEnabled = piece.firstSpecialMovesEnabled
        firstSpecialMoves = piece.firstSpecialMoves
        selectedFirstSpecialMoveIndex = firstSpecialMoves.isEmpty ? nil : 0
        artworkBase64 = piece.artworkBase64
        artworkMimeType = piece.artworkMimeType
        showsOutline = piece.showsOutline
        usesTeamColor = piece.usesTeamColor
        usesCustomTeamColor = piece.usesCustomTeamColor
        if let hex = piece.customTeamWhiteColorHex ?? piece.customTeamColorHex, let color = UIColor(hexString: hex) {
            teamWhiteColor = Color(uiColor: color)
        } else {
            teamWhiteColor = Color(red: 0.96, green: 0.95, blue: 0.91)
        }
        if let hex = piece.customTeamBlackColorHex, let color = UIColor(hexString: hex) {
            teamBlackColor = Color(uiColor: color)
        } else if let hex = piece.customTeamColorHex, let color = UIColor(hexString: hex) {
            teamBlackColor = Color(uiColor: color)
        } else {
            teamBlackColor = Color(red: 0.20, green: 0.22, blue: 0.25)
        }
        if let hex = piece.customColorHex, let color = UIColor(hexString: hex) {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
            color.getRed(&r, green: &g, blue: &b, alpha: &a)
            red = Double(r); green = Double(g); blue = Double(b); alpha = Double(a)
            colorMode = "RGBA"
        }
        board.selectedPiece = piece
    }
}



private struct VectorDirectionCell: Hashable {
    let x: Int
    let y: Int
}

private struct VectorDirectionGrid: View {
    @Binding var vectors: [MovementVector]
    let range: Int
    private let cells: [VectorDirectionCell] = Array((-3...3).reversed()).flatMap { y in
        (-3...3).map { x in VectorDirectionCell(x: x, y: y) }
    }.filter { $0.x != 0 || $0.y != 0 }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
            ForEach(cells, id: \.self) { point in
                let active = vectors.contains { normalized($0.file, $0.rank) == point }
                Button {
                    if let index = vectors.firstIndex(where: { normalized($0.file, $0.rank) == point }) {
                        vectors.remove(at: index)
                    } else {
                        vectors.append(MovementVector(file: point.x * range, rank: point.y * range))
                    }
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(active ? Color.accentColor.opacity(0.22) : Color(.tertiarySystemGroupedBackground))
                        Image(systemName: arrowName(point.x, point.y))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(active ? Color.accentColor : Color.secondary)
                    }.frame(height: 39)
                }.buttonStyle(.plain)
                    .accessibilityLabel("X \(point.x), Y \(point.y)")
            }
        }.padding(.vertical, 4)
    }

    private func normalized(_ x: Int, _ y: Int) -> VectorDirectionCell {
        var a = abs(x), b = abs(y)
        while b != 0 { let r = a % b; a = b; b = r }
        let d = max(1, a)
        return VectorDirectionCell(x: x / d, y: y / d)
    }

    private func arrowName(_ x: Int, _ y: Int) -> String {
        switch (x, y) {
        case (0, 1): return "arrow.up"
        case (0, -1): return "arrow.down"
        case (1, 0): return "arrow.right"
        case (-1, 0): return "arrow.left"
        case (1, 1): return "arrow.up.right"
        case (-1, 1): return "arrow.up.left"
        case (1, -1): return "arrow.down.right"
        case (-1, -1): return "arrow.down.left"
        default: return "plus"
        }
    }
}

struct PieceToken: View {
    let definition: PieceDefinition
    var size: CGFloat
    var side: PieceSide? = nil

    private var isStandardChessPiece: Bool {
        definition.shape == .glyph &&
        ["pawn", "rook", "knight", "bishop", "queen", "king"].contains(definition.name.lowercased())
    }

    private var customTint: Color {
        if let hex = definition.customColorHex, let uiColor = UIColor(hexString: hex) {
            return Color(uiColor)
        }
        return definition.color.color
    }

    private var teamTint: Color {
        if definition.usesTeamColor {
            if definition.usesCustomTeamColor, let side {
                let sideHex = side == .white
                    ? definition.customTeamWhiteColorHex
                    : definition.customTeamBlackColorHex
                if let hex = sideHex ?? definition.customTeamColorHex,
                   let color = UIColor(hexString: hex) {
                    return Color(uiColor: color)
                }
                return side.tint
            }
            if let side { return side.tint }
        }
        return customTint
    }

    private var outlineTint: Color {
        guard let side else { return Color.primary }
        return side == .white
            ? Color(red: 0.20, green: 0.22, blue: 0.25)
            : Color.white
    }

    var body: some View {
        ZStack {
            if let encoded = definition.artworkBase64, let data = Data(base64Encoded: encoded) {
                if definition.usesTeamColor || definition.showsOutline {
                    ArtworkPieceView(data: data,
                                     isSVG: definition.artworkMimeType == "image/svg+xml",
                                     fill: teamTint,
                                     outline: definition.showsOutline ? outlineTint : nil,
                                     size: size)
                } else if definition.artworkMimeType == "image/svg+xml" {
                    SVGArtworkView(data: data)
                } else if let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFit()
                }
            } else if isStandardChessPiece {
                ChessPieceSilhouette(name: definition.name)
                    .fill(pieceFill)
                    .overlay {
                        ChessPieceSilhouette(name: definition.name)
                            .stroke(pieceOutline, style: StrokeStyle(lineWidth: max(1.15, size * 0.065), lineJoin: .round))
                    }
                    .shadow(color: .black.opacity(side == .white ? 0.16 : 0.28), radius: size * 0.045, x: 0, y: size * 0.035)
            } else if definition.shape != .glyph {
                Image(systemName: definition.shape.symbolName)
                    .font(.system(size: size * 0.88, weight: .semibold))
                    .foregroundStyle(teamTint)
                    .modifier(OutlineEffect(color: outlineTint, enabled: definition.showsOutline, width: max(1, size * 0.035)))
                Text(definition.symbol)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(teamTint)
                    .modifier(OutlineEffect(color: outlineTint, enabled: definition.showsOutline, width: max(1, size * 0.035)))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            } else {
                Text(definition.symbol.isEmpty ? "✦" : definition.symbol)
                    .font(.system(size: size * 0.82, weight: .semibold))
                    .foregroundStyle(teamTint)
                    .modifier(OutlineEffect(color: outlineTint, enabled: definition.showsOutline, width: max(1.5, size * 0.055)))
                    .minimumScaleFactor(0.35)
                    .lineLimit(1)
            }

            if let side {
                Circle()
                    .fill(side == .white ? Color.white : Color.black)
                    .frame(width: max(7, size * 0.19), height: max(7, size * 0.19))
                    .overlay(Circle().stroke(side == .white ? Color.black.opacity(0.7) : Color.white, lineWidth: 1))
                    .overlay {
                        Text(side == .white ? "W" : "B")
                            .font(.system(size: max(5, size * 0.105), weight: .heavy, design: .rounded))
                            .foregroundStyle(side == .white ? Color.black : Color.white)
                    }
                    .frame(width: size, height: size, alignment: .topTrailing)
                    .offset(x: size * 0.015, y: -size * 0.015)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(side == .white ? Text("White piece: \(definition.name)") : side == .black ? Text("Black piece: \(definition.name)") : Text("Custom piece: \(definition.name)"))
    }

    // Standard chess pieces always use their side's traditional colors.
    // Custom team-color settings apply only to custom pieces.
    private var pieceFill: Color { side?.tint ?? customTint }

    private var pieceOutline: Color {
        guard let side else { return customTint.opacity(0.95) }
        return side == .white
            ? Color(red: 0.20, green: 0.22, blue: 0.25)
            : Color.white
    }
}


private struct OutlineEffect: ViewModifier {
    let color: Color
    let enabled: Bool
    let width: CGFloat

    func body(content: Content) -> some View {
        if enabled {
            content
                .shadow(color: color, radius: 0, x: -width, y: 0)
                .shadow(color: color, radius: 0, x: width, y: 0)
                .shadow(color: color, radius: 0, x: 0, y: -width)
                .shadow(color: color, radius: 0, x: 0, y: width)
                .shadow(color: color, radius: 0, x: -width * 0.7, y: -width * 0.7)
                .shadow(color: color, radius: 0, x: width * 0.7, y: -width * 0.7)
                .shadow(color: color, radius: 0, x: -width * 0.7, y: width * 0.7)
                .shadow(color: color, radius: 0, x: width * 0.7, y: width * 0.7)
        } else {
            content
        }
    }
}

private struct ArtworkPieceView: View {
    let data: Data
    let isSVG: Bool
    let fill: Color
    let outline: Color?
    let size: CGFloat

    var body: some View {
        ZStack {
            if let outline {
                outline.mask(mask).offset(x: -size * 0.055, y: 0)
                outline.mask(mask).offset(x: size * 0.055, y: 0)
                outline.mask(mask).offset(x: 0, y: -size * 0.055)
                outline.mask(mask).offset(x: 0, y: size * 0.055)
                outline.mask(mask).offset(x: -size * 0.04, y: -size * 0.04)
                outline.mask(mask).offset(x: size * 0.04, y: -size * 0.04)
                outline.mask(mask).offset(x: -size * 0.04, y: size * 0.04)
                outline.mask(mask).offset(x: size * 0.04, y: size * 0.04)
            }
            fill.mask(mask)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private var mask: some View {
        if isSVG {
            SVGArtworkView(data: data)
        } else if let image = UIImage(data: data) {
            Image(uiImage: image)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color.white)
        }
    }
}

private struct SVGArtworkView: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> SVGCanvasView {
        let view = SVGCanvasView()
        view.load(data: data)
        return view
    }

    func updateUIView(_ view: SVGCanvasView, context: Context) {
        view.load(data: data)
    }
}

private final class SVGCanvasView: UIView {
    private var parsedView: UIView?
    private var svgLayer: SVGLayer?
    private var loadedData: Data?

    func load(data: Data) {
        guard loadedData != data else { return }
        loadedData = data
        parsedView?.removeFromSuperview()
        svgLayer = nil

        let rendered = UIView(SVGData: data) { [weak self] layer in
            DispatchQueue.main.async {
                guard let self else { return }
                self.svgLayer = layer
                self.setNeedsLayout()
                self.layoutIfNeeded()
            }
        }
        rendered.backgroundColor = .clear
        rendered.isOpaque = false
        parsedView = rendered
        addSubview(rendered)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        parsedView?.frame = bounds
        if let svgLayer {
            svgLayer.resizeToFit(bounds)
        }
    }
}

private extension UIColor {
    convenience init?(hexString: String) {
        let value = hexString.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard value.count == 6 || value.count == 8, let number = UInt64(value, radix: 16) else { return nil }
        let r = CGFloat((number >> (value.count == 8 ? 24 : 16)) & 255) / 255
        let g = CGFloat((number >> (value.count == 8 ? 16 : 8)) & 255) / 255
        let b = CGFloat((number >> (value.count == 8 ? 8 : 0)) & 255) / 255
        let a = value.count == 8 ? CGFloat(number & 255) / 255 : 1
        self.init(red: r, green: g, blue: b, alpha: a)
    }
}

/// Clean, scalable vector silhouettes for the six standard chess pieces.
/// The paths are drawn in normalized coordinates so every board cell uses the
/// same geometry at every supported board size.
private struct ChessPieceSilhouette: Shape {
    let name: String

    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }

        var p = Path()
        func polygon(_ points: [(CGFloat, CGFloat)]) {
            guard let first = points.first else { return }
            p.move(to: point(first.0, first.1))
            for item in points.dropFirst() { p.addLine(to: point(item.0, item.1)) }
            p.closeSubpath()
        }
        func base() {
            p.move(to: point(0.18, 0.88))
            p.addQuadCurve(to: point(0.25, 0.79), control: point(0.18, 0.82))
            p.addLine(to: point(0.75, 0.79))
            p.addQuadCurve(to: point(0.82, 0.88), control: point(0.82, 0.82))
            p.addLine(to: point(0.82, 0.93))
            p.addQuadCurve(to: point(0.76, 0.97), control: point(0.82, 0.97))
            p.addLine(to: point(0.24, 0.97))
            p.addQuadCurve(to: point(0.18, 0.93), control: point(0.18, 0.97))
            p.closeSubpath()
            p.move(to: point(0.27, 0.78))
            p.addLine(to: point(0.73, 0.78))
            p.addLine(to: point(0.70, 0.73))
            p.addLine(to: point(0.30, 0.73))
            p.closeSubpath()
        }

        switch name.lowercased() {
        case "pawn":
            p.addEllipse(in: CGRect(x: point(0.37, 0.12).x, y: point(0.37, 0.12).y,
                                    width: rect.width * 0.26, height: rect.height * 0.23))
            p.move(to: point(0.43, 0.34))
            p.addLine(to: point(0.57, 0.34))
            p.addLine(to: point(0.63, 0.63))
            p.addQuadCurve(to: point(0.70, 0.73), control: point(0.68, 0.68))
            p.addLine(to: point(0.30, 0.73))
            p.addQuadCurve(to: point(0.37, 0.63), control: point(0.32, 0.68))
            p.closeSubpath()
            base()
        case "rook":
            polygon([(0.25,0.14),(0.39,0.14),(0.39,0.25),(0.45,0.25),(0.45,0.14),
                     (0.55,0.14),(0.55,0.25),(0.61,0.25),(0.61,0.14),(0.75,0.14),
                     (0.73,0.38),(0.68,0.42),(0.65,0.70),(0.72,0.75),(0.28,0.75),
                     (0.35,0.70),(0.32,0.42),(0.27,0.38)])
            base()
        case "bishop":
            p.move(to: point(0.50,0.10))
            p.addCurve(to: point(0.68,0.40), control1: point(0.73,0.17), control2: point(0.69,0.31))
            p.addQuadCurve(to: point(0.64,0.69), control: point(0.67,0.55))
            p.addLine(to: point(0.72,0.75))
            p.addLine(to: point(0.28,0.75))
            p.addLine(to: point(0.36,0.69))
            p.addQuadCurve(to: point(0.32,0.40), control: point(0.33,0.55))
            p.addCurve(to: point(0.50,0.10), control1: point(0.31,0.31), control2: point(0.27,0.17))
            p.closeSubpath()
            p.move(to: point(0.54,0.23))
            p.addLine(to: point(0.46,0.34))
            base()
        case "queen":
            polygon([(0.24,0.22),(0.34,0.38),(0.40,0.19),(0.50,0.36),(0.60,0.19),
                     (0.66,0.38),(0.76,0.22),(0.70,0.67),(0.74,0.75),(0.26,0.75),
                     (0.30,0.67)])
            for x in [0.24, 0.40, 0.60, 0.76] {
                p.addEllipse(in: CGRect(x: point(x - 0.045, 0.12).x, y: point(x - 0.045, 0.12).y,
                                        width: rect.width * 0.09, height: rect.height * 0.09))
            }
            base()
        case "king":
            polygon([(0.44,0.16),(0.56,0.16),(0.56,0.31),(0.68,0.31),(0.68,0.42),
                     (0.61,0.47),(0.65,0.69),(0.73,0.75),(0.27,0.75),(0.35,0.69),
                     (0.39,0.47),(0.32,0.42),(0.32,0.31),(0.44,0.31)])
            base()
        case "knight":
            p.move(to: point(0.26,0.75))
            p.addCurve(to: point(0.31,0.42), control1: point(0.20,0.60), control2: point(0.20,0.49))
            p.addCurve(to: point(0.47,0.14), control1: point(0.28,0.27), control2: point(0.37,0.17))
            p.addLine(to: point(0.57,0.27))
            p.addLine(to: point(0.72,0.22))
            p.addLine(to: point(0.66,0.40))
            p.addLine(to: point(0.76,0.48))
            p.addLine(to: point(0.64,0.53))
            p.addLine(to: point(0.68,0.75))
            p.closeSubpath()
            p.addEllipse(in: CGRect(x: point(0.39,0.31).x, y: point(0.39,0.31).y,
                                    width: rect.width * 0.045, height: rect.height * 0.045))
            base()
        default:
            p.addEllipse(in: rect.insetBy(dx: rect.width * 0.2, dy: rect.height * 0.2))
        }
        return p
    }
}


private struct ArtworkDocumentPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let svgType = UTType(filenameExtension: "svg") ?? .data
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.png, svgType, .image, .data],
                                                    asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void

        init(onPick: @escaping (URL) -> Void) {
            self.onPick = onPick
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            onPick(url)
        }
    }
}
