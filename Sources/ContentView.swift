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

    private let light = Color(red: 0.91, green: 0.90, blue: 0.86)
    private let dark = Color(red: 0.55, green: 0.59, blue: 0.56)

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Custom match").font(.title2.weight(.semibold))
                        Text(board.spawnMode ? "Tap a square to spawn a piece" : "Tap a piece, then a destination")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        board.spawnMode.toggle()
                    } label: {
                        Label(board.spawnMode ? "Finish spawning" : "Spawn", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 13).padding(.vertical, 9)
                            .background(board.spawnMode ? Color.blue.opacity(0.14) : Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }

                VStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { rank in
                        HStack(spacing: 0) {
                            ForEach(0..<8, id: \.self) { file in
                                let index = rank * 8 + file
                                Button {
                                    board.tapSquare(index)
                                } label: {
                                    ZStack {
                                        (rank + file).isMultiple(of: 2) ? light : dark
                                        if board.selectedSquare == index {
                                            Color.blue.opacity(0.30)
                                        }
                                        if let piece = board.squares[index] {
                                            Text(piece.definition.symbol)
                                                .font(.system(size: 34, weight: .regular))
                                                .foregroundStyle(piece.side == .white ? Color.white : Color.black)
                                                .shadow(color: .black.opacity(0.22), radius: 1, y: 1)
                                        }
                                    }
                                    .aspectRatio(1, contentMode: .fit)
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.primary.opacity(0.12), lineWidth: 1))

                if board.spawnMode {
                    HStack {
                        Picker("Side", selection: $board.spawnSide) {
                            ForEach(PieceSide.allCases) { side in Text(side.rawValue).tag(side) }
                        }
                        .pickerStyle(.segmented)
                        Text("Piece: \(board.selectedPiece.name)")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    Text("Select a piece in Workshop to change the spawn tool.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                HStack {
                    Button("Clear board", role: .destructive) {
                        board.squares = Array(repeating: nil, count: 64)
                    }
                    Spacer()
                    Button("Reset") { board.resetBoard() }
                }
                .font(.subheadline.weight(.medium))
                Spacer(minLength: 0)
            }
            .padding()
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

    var body: some View {
        NavigationStack {
            Form {
                Section("Piece preview") {
                    HStack(spacing: 16) {
                        Text(customSymbol).font(.system(size: 46))
                            .frame(width: 76, height: 76)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading) {
                            Text(customName).font(.headline)
                            Text("Custom piece").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Appearance") {
                    TextField("Piece name", text: $customName)
                    TextField("Symbol (emoji or character)", text: $customSymbol)
                }
                Section("Movement") {
                    Text("Movement editor is the next milestone. Pieces are stored as data-driven definitions.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Picker("Movement type", selection: $board.selectedPiece.movementKind) {
                        ForEach(MovementKind.allCases) { kind in Text(kind.rawValue).tag(kind) }
                    }
                }
                Section("Spawn library") {
                    ForEach(PieceDefinition.examples) { piece in
                        Button {
                            board.selectedPiece = piece
                        } label: {
                            HStack {
                                Text(piece.symbol).font(.title2).frame(width: 34)
                                VStack(alignment: .leading) {
                                    Text(piece.name).foregroundStyle(.primary)
                                    Text(piece.movementKind.rawValue).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if board.selectedPiece.id == piece.id {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                    Button {
                        let definition = PieceDefinition(name: customName.isEmpty ? "My Piece" : customName,
                                                         symbol: customSymbol.isEmpty ? "✦" : customSymbol,
                                                         movementKind: board.selectedPiece.movementKind,
                                                         vectors: board.selectedPiece.vectors)
                        board.selectedPiece = definition
                    } label: {
                        Label("Use this piece for spawning", systemImage: "plus.circle")
                    }
                }
            }
            .navigationTitle("Piece workshop")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
