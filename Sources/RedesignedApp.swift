import SwiftUI

private enum StudioPalette {
    static let canvas = Color(red: 0.055, green: 0.067, blue: 0.075)
    static let surface = Color(red: 0.105, green: 0.125, blue: 0.137)
    static let raised = Color(red: 0.145, green: 0.169, blue: 0.180)
    static let line = Color.white.opacity(0.075)
    static let lime = Color(red: 0.72, green: 0.88, blue: 0.36)
    static let mint = Color(red: 0.31, green: 0.79, blue: 0.67)
    static let muted = Color(red: 0.61, green: 0.67, blue: 0.68)
}

struct ContentView: View {
    @StateObject private var board = BoardModel()
    @AppStorage("customChess.language") private var languageCode = "en"
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                HomeDashboard(board: board, openPlay: { selectedTab = 1 }, openStudio: { selectedTab = 2 }, openLibrary: { selectedTab = 3 })
            }
            .tabItem { Label("Home", systemImage: "square.grid.2x2.fill") }
            .tag(0)

            NavigationStack {
                PlayLanding(board: board)
            }
            .tabItem { Label("Play", systemImage: "gamecontroller.fill") }
            .tag(1)

            NavigationStack {
                StudioLanding(board: board)
            }
            .tabItem { Label("Studio", systemImage: "hammer.fill") }
            .tag(2)

            NavigationStack {
                LibraryLanding(board: board)
            }
            .tabItem { Label("Library", systemImage: "books.vertical.fill") }
            .tag(3)

            NavigationStack {
                SettingsLanding()
            }
            .tabItem { Label("Settings", systemImage: "gearshape.fill") }
            .tag(4)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            EmptyView()
        }
        .environment(\.locale, Locale(identifier: languageCode))
        .tint(StudioPalette.lime)
        .toolbarBackground(StudioPalette.canvas, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .preferredColorScheme(.dark)
    }
}

private struct HomeDashboard: View {
    @ObservedObject var board: BoardModel
    let openPlay: () -> Void
    let openStudio: () -> Void
    let openLibrary: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("CUSTOM CHESS MAKER")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(2.2)
                            .foregroundStyle(StudioPalette.lime)
                        Text("Build your own chess")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Your board. Your pieces. Your rules.")
                            .font(.subheadline)
                            .foregroundStyle(StudioPalette.muted)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chessboard")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(StudioPalette.lime)
                        .frame(width: 64, height: 64)
                        .background(StudioPalette.raised, in: RoundedRectangle(cornerRadius: 20))
                }
                .padding(.top, 12)

                Button(action: openPlay) {
                    ZStack(alignment: .bottomLeading) {
                        RoundedRectangle(cornerRadius: 26)
                            .fill(LinearGradient(colors: [Color(red: 0.25, green: 0.43, blue: 0.31), Color(red: 0.11, green: 0.22, blue: 0.20)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        HStack {
                            VStack(alignment: .leading, spacing: 9) {
                                Text("CONTINUE")
                                    .font(.system(size: 10, weight: .heavy))
                                    .tracking(2)
                                    .foregroundStyle(StudioPalette.lime)
                                Text("Open your board")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("\(board.boardWidth) × \(board.boardHeight)  ·  \(board.pieceLibrary.count) custom pieces")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.72))
                                Label("Enter match", systemImage: "arrow.right")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(StudioPalette.canvas)
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 10)
                                    .background(StudioPalette.lime, in: Capsule())
                                    .padding(.top, 5)
                            }
                            Spacer()
                            MiniBoardPreview(board: board)
                                .frame(width: 112, height: 112)
                                .rotationEffect(.degrees(-5))
                        }
                        .padding(22)
                    }
                    .frame(height: 205)
                    .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.white.opacity(0.10), lineWidth: 1))
                }
                .buttonStyle(.plain)

                HStack {
                    Text("WORKSPACE")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(1.8)
                        .foregroundStyle(StudioPalette.muted)
                    Spacer()
                    Text("3 TOOLS")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(StudioPalette.muted.opacity(0.7))
                }

                HStack(spacing: 12) {
                    HomeToolCard(title: "Piece studio", subtitle: "Design movement & look", symbol: "puzzlepiece.extension.fill", tint: StudioPalette.mint, action: openStudio)
                    HomeToolCard(title: "Saved boards", subtitle: "\(board.savedBoards.count) layouts stored", symbol: "square.stack.3d.up.fill", tint: StudioPalette.lime, action: openLibrary)
                }

                VStack(alignment: .leading, spacing: 13) {
                    Text("YOUR CREATION")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(1.8)
                        .foregroundStyle(StudioPalette.muted)
                    HStack(spacing: 12) {
                        StatTile(value: "\(board.boardWidth)×\(board.boardHeight)", label: "Board size", symbol: "square.grid.3x3")
                        StatTile(value: "\(board.pieceLibrary.count)", label: "Custom pieces", symbol: "sparkles")
                        StatTile(value: "\(board.moveLog.count)", label: "Moves played", symbol: "arrow.left.arrow.right")
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(StudioPalette.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct HomeToolCard: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let symbol: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    Text(subtitle).font(.caption).foregroundStyle(StudioPalette.muted).lineLimit(2)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(tint)
            }
            .padding(15)
            .frame(maxWidth: .infinity, minHeight: 142, alignment: .leading)
            .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(StudioPalette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct StatTile: View {
    let value: String
    let label: LocalizedStringKey
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: symbol).font(.caption.weight(.bold)).foregroundStyle(StudioPalette.lime)
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(.white)
            Text(label).font(.system(size: 10, weight: .medium)).foregroundStyle(StudioPalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct MiniBoardPreview: View {
    @ObservedObject var board: BoardModel

    var body: some View {
        GeometryReader { proxy in
            let columns = max(1, board.boardWidth)
            let rows = max(1, board.boardHeight)
            let cell = min(proxy.size.width / CGFloat(columns), proxy.size.height / CGFloat(rows))
            VStack(spacing: 0) {
                ForEach(0..<rows, id: \.self) { rank in
                    HStack(spacing: 0) {
                        ForEach(0..<columns, id: \.self) { file in
                            let index = rank * columns + file
                            ZStack {
                                (rank + file).isMultiple(of: 2) ? Color(red: 0.91, green: 0.88, blue: 0.75) : Color(red: 0.37, green: 0.57, blue: 0.43)
                                if index < board.squares.count, let piece = board.squares[index] {
                                    Text(piece.definition.symbol)
                                        .font(.system(size: cell * 0.56, weight: .bold))
                                        .foregroundStyle(piece.side == .white ? Color.black.opacity(0.75) : Color.white)
                                }
                            }
                            .frame(width: cell, height: cell)
                        }
                    }
                }
            }
            .frame(width: cell * CGFloat(columns), height: cell * CGFloat(rows))
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct MatchWorkspaceScreen: View {
    @ObservedObject var board: BoardModel
    @State private var boardName = ""
    @State private var showSizeEditor = false
    @State private var width = 8
    @State private var height = 8

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("MATCH WORKSPACE")
                            .font(.system(size: 10, weight: .heavy)).tracking(1.8)
                            .foregroundStyle(StudioPalette.lime)
                        Text("Your board")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Button {
                        board.spawnMode.toggle()
                    } label: {
                        Label(board.spawnMode ? "Done" : "Spawn", systemImage: board.spawnMode ? "checkmark" : "plus")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(StudioPalette.canvas)
                            .padding(.horizontal, 14).padding(.vertical, 11)
                            .background(StudioPalette.lime, in: Capsule())
                    }
                    .disabled(board.chainCaptureSquare != nil)
                }

                HStack(spacing: 10) {
                    Circle().fill(board.gameStatus.contains("Checkmate") || board.gameStatus == "Stalemate" ? Color.orange : StudioPalette.mint)
                        .frame(width: 9, height: 9)
                    Text(LocalizedStringKey(board.gameStatus))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    Spacer()
                    Text("\(board.boardWidth) × \(board.boardHeight)")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(StudioPalette.lime)
                }
                .padding(14)
                .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 16))

                boardView
                HStack(spacing: 10) {
                    Button {
                        width = board.boardWidth
                        height = board.boardHeight
                        showSizeEditor = true
                    } label: {
                        Label("Board size", systemImage: "aspectratio")
                    }
                    .buttonStyle(WorkspaceSecondaryButton())
                    Button { board.undoMove() } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                    }
                    .buttonStyle(WorkspaceSecondaryButton())
                    .disabled(!board.canUndo)
                    Button { board.resetBoard() } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(WorkspaceSecondaryButton())
                }

                if board.spawnMode {
                    spawnWorkspace
                } else {
                    HStack(spacing: 12) {
                        Image(systemName: "info.circle.fill").foregroundStyle(StudioPalette.mint)
                        Text("Select a piece, then tap a highlighted square to move.")
                            .font(.caption).foregroundStyle(StudioPalette.muted)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 15))
                }

                HStack(spacing: 10) {
                    CaptureCounter(title: "White captured", count: board.capturedByWhite.count, symbol: "circle.fill", tint: Color.white)
                    CaptureCounter(title: "Black captured", count: board.capturedByBlack.count, symbol: "circle.fill", tint: Color.gray)
                }

                if !board.moveLog.isEmpty {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            Text("Move history").font(.headline).foregroundStyle(.white)
                            Spacer()
                            Text("\(board.moveLog.count)").font(.caption.monospacedDigit()).foregroundStyle(StudioPalette.muted)
                        }
                        ForEach(Array(board.moveLog.suffix(6).enumerated()), id: \.offset) { _, move in
                            Text(move).font(.system(.caption, design: .monospaced)).foregroundStyle(StudioPalette.muted)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(15)
                    .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 17))
                }

                HStack(spacing: 9) {
                    TextField("Board name", text: $boardName)
                        .padding(.horizontal, 12).frame(height: 44)
                        .background(StudioPalette.raised, in: RoundedRectangle(cornerRadius: 12))
                    Button {
                        board.saveCurrentBoard(named: boardName)
                        boardName = ""
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                            .font(.headline).foregroundStyle(StudioPalette.canvas)
                            .frame(width: 46, height: 44)
                            .background(StudioPalette.lime, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(boardName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Button(role: .destructive) { board.clearBoard() } label: {
                        Image(systemName: "trash").foregroundStyle(.red)
                            .frame(width: 44, height: 44)
                            .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .padding(15)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(StudioPalette.canvas.ignoresSafeArea())
        .navigationTitle("Match")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sheet(item: $board.pendingPromotion) { request in
            NavigationStack {
                List(request.options) { option in
                    Button { board.choosePromotion(option) } label: {
                        HStack(spacing: 12) {
                            PieceToken(definition: option, size: 38, side: request.side)
                            Text(LocalizedStringKey(option.name)).foregroundStyle(.primary)
                        }
                    }
                }
                .navigationTitle("Choose promotion")
                .navigationBarTitleDisplayMode(.inline)
            }
            .interactiveDismissDisabled()
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showSizeEditor) {
            NavigationStack {
                Form {
                    Section("Dimensions") {
                        Stepper("Width: \(width)", value: $width, in: 4...20)
                        Stepper("Height: \(height)", value: $height, in: 4...20)
                    }
                }
                .navigationTitle("Custom board size")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showSizeEditor = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Apply") {
                            board.setBoardSize(width: width, height: height)
                            showSizeEditor = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private var boardView: some View {
        GeometryReader { geometry in
            let cell = geometry.size.width / CGFloat(board.boardWidth)
            VStack(spacing: 0) {
                ForEach(0..<board.boardHeight, id: \.self) { rank in
                    HStack(spacing: 0) {
                        ForEach(0..<board.boardWidth, id: \.self) { file in
                            let index = rank * board.boardWidth + file
                            Button { board.tapSquare(index) } label: {
                                ZStack {
                                    (rank + file).isMultiple(of: 2)
                                        ? Color(red: 0.91, green: 0.89, blue: 0.78)
                                        : Color(red: 0.37, green: 0.57, blue: 0.43)
                                    if board.legalTargets.contains(index) {
                                        Circle().fill(Color.black.opacity(0.28))
                                            .frame(width: cell * 0.22, height: cell * 0.22)
                                    }
                                    if board.selectedSquare == index {
                                        Color(red: 0.95, green: 0.79, blue: 0.25).opacity(0.55)
                                    }
                                    if index < board.squares.count, let piece = board.squares[index] {
                                        PieceToken(definition: piece.definition, size: cell * 0.82, side: piece.side)
                                    }
                                }
                                .frame(width: cell, height: cell)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .aspectRatio(CGFloat(board.boardWidth) / CGFloat(board.boardHeight), contentMode: .fit)
        .padding(8)
        .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(StudioPalette.line, lineWidth: 1))
    }

    private var spawnWorkspace: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Piece placement").font(.headline).foregroundStyle(.white)
            Picker("Side", selection: $board.spawnSide) {
                ForEach(PieceSide.allCases) { side in
                    Text(LocalizedStringKey(side.rawValue)).tag(side)
                }
            }
            .pickerStyle(.segmented)
            Menu {
                Section("Standard pieces") {
                    ForEach(BoardModel.standardSpawnPieces) { piece in
                        Button { board.selectedPiece = piece } label: {
                            Label(LocalizedStringKey(piece.name), systemImage: "chess.pawn")
                        }
                    }
                }
                Section("Custom pieces") {
                    ForEach(board.pieceLibrary) { piece in
                        Button { board.selectedPiece = piece } label: {
                            Text("\(piece.symbol)  \(piece.name)")
                        }
                    }
                }
            } label: {
                HStack(spacing: 11) {
                    PieceToken(definition: board.selectedPiece, size: 34, side: board.spawnSide)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Selected piece").font(.caption).foregroundStyle(StudioPalette.muted)
                        Text(LocalizedStringKey(board.selectedPiece.name)).font(.headline).foregroundStyle(.white)
                    }
                    Spacer()
                    Image(systemName: "chevron.down").foregroundStyle(StudioPalette.muted)
                }
                .padding(12)
                .background(StudioPalette.raised, in: RoundedRectangle(cornerRadius: 13))
            }
            Text("Tap an empty square to place the selected piece. Tap an occupied square to remove it.")
                .font(.caption).foregroundStyle(StudioPalette.muted)
        }
        .padding(15)
        .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 18))
    }
}

private struct WorkspaceSecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 42)
            .background(configuration.isPressed ? StudioPalette.raised : StudioPalette.surface, in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct CaptureCounter: View {
    let title: LocalizedStringKey
    let count: Int
    let symbol: String
    let tint: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(count)").font(.headline.monospacedDigit()).foregroundStyle(.white)
                Text(title).font(.system(size: 10, weight: .medium)).foregroundStyle(StudioPalette.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct PlayLanding: View {
    @ObservedObject var board: BoardModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                sectionHeading("Play", detail: "A live sandbox for testing your rules.")
                NavigationLink {
                    MatchWorkspaceScreen(board: board)
                } label: {
                    HStack(spacing: 15) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 21, weight: .bold))
                            .foregroundStyle(StudioPalette.canvas)
                            .frame(width: 54, height: 54)
                            .background(StudioPalette.lime, in: RoundedRectangle(cornerRadius: 17))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Open board").font(.headline).foregroundStyle(.white)
                            Text("Move pieces, test captures and promotions").font(.caption).foregroundStyle(StudioPalette.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(StudioPalette.muted)
                    }
                    .padding(17)
                    .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 21))
                }
                .buttonStyle(.plain)

                HStack(spacing: 12) {
                    StatTile(value: "\(board.boardWidth) × \(board.boardHeight)", label: "Current dimensions", symbol: "grid")
                    StatTile(value: "\(board.moveLog.count)", label: "Move history", symbol: "list.number")
                }
                Text("The board workspace keeps your custom movement, capture rules, team colors and promotion settings.")
                    .font(.subheadline)
                    .foregroundStyle(StudioPalette.muted)
                    .padding(17)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 18))
            }
            .padding(18)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(StudioPalette.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct StudioLanding: View {
    @ObservedObject var board: BoardModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                sectionHeading("Studio", detail: "Build pieces and configure how they behave.")
                NavigationLink {
                    PieceWorkshopScreen(board: board)
                } label: {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("Piece workshop", systemImage: "puzzlepiece.extension.fill")
                                .font(.headline)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                        }
                        .foregroundStyle(.white)
                        Text("Create a piece from a shape, glyph or imported PNG/SVG. Configure vectors, slide ranges, jump movement, captures and promotion targets.")
                            .font(.subheadline)
                            .foregroundStyle(StudioPalette.muted)
                        HStack {
                            Text("\(board.pieceLibrary.count) PIECES IN LIBRARY")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1.4)
                                .foregroundStyle(StudioPalette.lime)
                            Spacer()
                            Text("Open editor").font(.caption.weight(.bold)).foregroundStyle(StudioPalette.lime)
                        }
                    }
                    .padding(19)
                    .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(StudioPalette.line, lineWidth: 1))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 10) {
                    Text("RULE SYSTEMS").font(.system(size: 11, weight: .heavy)).tracking(1.7).foregroundStyle(StudioPalette.muted)
                    StudioFeatureRow(symbol: "arrow.left.arrow.right", title: "Movement vectors", detail: "Set X/Y direction, step, slide or jump for each vector.")
                    StudioFeatureRow(symbol: "arrow.up.forward", title: "Capture behavior", detail: "Separate movement and capture vectors, plus checkers-style jumps.")
                    StudioFeatureRow(symbol: "repeat", title: "Chain captures", detail: "Choose whether a successful jump can continue.")
                    StudioFeatureRow(symbol: "arrow.left.and.right", title: "Castling", detail: "King and rook can castle when the path is clear and safe.")
                    StudioFeatureRow(symbol: "crown", title: "Promotion", detail: "Choose standard or custom promotion targets.")
                    StudioFeatureRow(symbol: "paintpalette", title: "Team appearance", detail: "Independent colors, outlines and imported artwork.")
                }
                .padding(17)
                .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 20))
            }
            .padding(18)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(StudioPalette.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct StudioFeatureRow: View {
    let symbol: String
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(StudioPalette.mint)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(detail).font(.caption).foregroundStyle(StudioPalette.muted)
            }
        }
        .padding(.vertical, 5)
    }
}

private struct LibraryLanding: View {
    @ObservedObject var board: BoardModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                sectionHeading("Library", detail: "Your saved board layouts and reusable setups.")
                if board.savedBoards.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "square.stack.3d.up")
                            .font(.system(size: 34))
                            .foregroundStyle(StudioPalette.lime)
                        Text("No saved boards yet").font(.headline).foregroundStyle(.white)
                        Text("Open a board, arrange your pieces and save the layout to find it here.")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(StudioPalette.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 45)
                    .padding(.horizontal, 24)
                    .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 22))
                } else {
                    ForEach(board.savedBoards) { preset in
                        HStack(spacing: 13) {
                            Image(systemName: "square.grid.3x3.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(StudioPalette.lime)
                                .frame(width: 48, height: 48)
                                .background(StudioPalette.raised, in: RoundedRectangle(cornerRadius: 14))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(preset.name).font(.headline).foregroundStyle(.white)
                                Text("\(preset.width) × \(preset.height) · \(preset.squares.compactMap { $0 }.count) pieces")
                                    .font(.caption).foregroundStyle(StudioPalette.muted)
                            }
                            Spacer()
                            Button {
                                board.loadBoard(preset)
                            } label: {
                                Image(systemName: "arrow.down.to.line")
                                    .foregroundStyle(StudioPalette.lime)
                                    .padding(10)
                                    .background(StudioPalette.raised, in: Circle())
                            }
                            .accessibilityLabel("Load board")
                        }
                        .padding(14)
                        .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: 18))
                        .contextMenu {
                            Button(role: .destructive) {
                                board.deleteBoard(preset)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(StudioPalette.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct SettingsLanding: View {
    @AppStorage("customChess.language") private var languageCode = "en"

    var body: some View {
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
            .background(StudioPalette.canvas.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
    }
}

private func sectionHeading(_ title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
    VStack(alignment: .leading, spacing: 5) {
        Text(title).font(.system(size: 29, weight: .bold, design: .rounded)).foregroundStyle(.white)
        Text(detail).font(.subheadline).foregroundStyle(StudioPalette.muted)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.top, 12)
}
