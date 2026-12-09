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

enum PieceShape: String, CaseIterable, Identifiable, Codable {
    case glyph = "Glyph"
    case circle = "Circle"
    case square = "Square"
    case diamond = "Diamond"
    case triangle = "Triangle"
    case star = "Star"
    case hexagon = "Hexagon"
    case capsule = "Capsule"
    case heart = "Heart"
    case bolt = "Bolt"
    case shield = "Shield"
    case crown = "Crown"
    case moon = "Moon"
    case sun = "Sun"
    case flame = "Flame"
    case leaf = "Leaf"
    case flower = "Flower"
    case paw = "Paw"
    case anchor = "Anchor"
    case flag = "Flag"
    case target = "Target"
    case atom = "Atom"
    case puzzle = "Puzzle"
    var id: String { rawValue }
    var symbolName: String {
        switch self {
        case .glyph: return "character"
        case .circle: return "circle.fill"
        case .square: return "square.fill"
        case .diamond: return "diamond.fill"
        case .triangle: return "triangle.fill"
        case .star: return "star.fill"
        case .hexagon: return "hexagon.fill"
        case .capsule: return "capsule.fill"
        case .heart: return "heart.fill"
        case .bolt: return "bolt.fill"
        case .shield: return "shield.fill"
        case .crown: return "crown.fill"
        case .moon: return "moon.fill"
        case .sun: return "sun.max.fill"
        case .flame: return "flame.fill"
        case .leaf: return "leaf.fill"
        case .flower: return "flower"
        case .paw: return "pawprint.fill"
        case .anchor: return "anchor"
        case .flag: return "flag.fill"
        case .target: return "scope"
        case .atom: return "atom"
        case .puzzle: return "puzzlepiece.fill"
        }
    }
}

enum PieceColor: String, CaseIterable, Identifiable, Codable {
    case blue = "Blue"
    case red = "Red"
    case green = "Green"
    case orange = "Orange"
    case purple = "Purple"
    case gold = "Gold"
    case graphite = "Graphite"
    case teal = "Teal"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .blue: return Color(red: 0.20, green: 0.43, blue: 0.72)
        case .red: return Color(red: 0.78, green: 0.28, blue: 0.27)
        case .green: return Color(red: 0.25, green: 0.55, blue: 0.39)
        case .orange: return Color(red: 0.88, green: 0.48, blue: 0.20)
        case .purple: return Color(red: 0.49, green: 0.38, blue: 0.68)
        case .gold: return Color(red: 0.78, green: 0.61, blue: 0.22)
        case .graphite: return Color(red: 0.28, green: 0.31, blue: 0.35)
        case .teal: return Color(red: 0.18, green: 0.55, blue: 0.56)
        }
    }
    var foreground: Color { self == .gold ? Color.black.opacity(0.78) : .white }
}


enum SpecialAttackBlockKind: String, CaseIterable, Identifiable, Codable {
    case event = "When activated"
    case condition = "If an enemy is in range"
    case target = "Choose nearest enemy"
    case effect = "Apply effect"
    case finish = "Finish ability"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .event: return "When activated"
        case .condition: return "Condition"
        case .target: return "Target"
        case .effect: return "Action"
        case .finish: return "Finish ability"
        }
    }
    var symbol: String {
        switch self {
        case .event: return "hand.tap.fill"
        case .condition: return "line.3.horizontal.decrease.circle"
        case .target: return "scope"
        case .effect: return "sparkles"
        case .finish: return "flag.checkered"
        }
    }
}

enum SpecialAttackTargetMode: String, CaseIterable, Identifiable, Codable {
    case nearestEnemy = "Nearest enemy"
    case nearestAlly = "Nearest ally"
    case nearestAny = "Nearest other piece"
    case allEnemies = "All enemies in range"
    case allAllies = "All allies in range"
    case nearestEmptySquare = "Nearest empty square"
    case selfPiece = "This piece"
    var id: String { rawValue }
}

enum SpecialAttackCondition: String, CaseIterable, Identifiable, Codable {
    case always = "Always"
    case enemyInRange = "At least one enemy is nearby"
    case allyInRange = "At least one ally is nearby"
    case targetIsEnemy = "Target is an enemy"
    case targetIsAlly = "Target is an ally"
    case targetSquareEmpty = "Target square is empty"
    var id: String { rawValue }
}

enum SpecialAttackEffect: String, CaseIterable, Identifiable, Codable {
    case capture = "Capture target"
    case push = "Push target away"
    case pull = "Pull target closer"
    case swap = "Swap places with target"
    case teleport = "Teleport to target square"
    case burstCapture = "Capture enemies around target"
    case cloneSelf = "Create a copy on target square"
    case leapBehind = "Leap behind target"
    var id: String { rawValue }
}

struct SpecialAttackBlock: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: SpecialAttackBlockKind
    var effect: SpecialAttackEffect = .capture
    var range: Int = 3
    var targetMode: SpecialAttackTargetMode = .nearestEnemy
    var condition: SpecialAttackCondition = .always

    private enum CodingKeys: String, CodingKey {
        case id, kind, effect, range, targetMode, condition
    }

    init(id: UUID = UUID(), kind: SpecialAttackBlockKind,
         effect: SpecialAttackEffect = .capture, range: Int = 3,
         targetMode: SpecialAttackTargetMode = .nearestEnemy,
         condition: SpecialAttackCondition = .always) {
        self.id = id
        self.kind = kind
        self.effect = effect
        self.range = max(1, min(20, range))
        self.targetMode = targetMode
        self.condition = condition
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        kind = try values.decode(SpecialAttackBlockKind.self, forKey: .kind)
        effect = try values.decodeIfPresent(SpecialAttackEffect.self, forKey: .effect) ?? .capture
        range = max(1, min(20, try values.decodeIfPresent(Int.self, forKey: .range) ?? 3))
        targetMode = try values.decodeIfPresent(SpecialAttackTargetMode.self, forKey: .targetMode) ?? .nearestEnemy
        condition = try values.decodeIfPresent(SpecialAttackCondition.self, forKey: .condition) ?? .always
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(kind, forKey: .kind)
        try values.encode(effect, forKey: .effect)
        try values.encode(range, forKey: .range)
        try values.encode(targetMode, forKey: .targetMode)
        try values.encode(condition, forKey: .condition)
    }
}

struct MovementVector: Identifiable, Codable, Hashable {
    var id = UUID()
    var file: Int
    var rank: Int
    /// nil inherits the piece-wide movement type.
    var movementKind: MovementKind? = nil
    /// nil inherits the piece-wide slide range; 0 means unlimited.
    var maxDistance: Int? = nil
}

struct PieceDefinition: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var movementKind: MovementKind
    var vectors: [MovementVector]
    var captureVectors: [MovementVector]? = nil
    var canCapture: Bool = true
    var canMoveToEmpty: Bool = true
    var shape: PieceShape = .glyph
    var color: PieceColor = .blue
    var mirrorsForBlack: Bool = false
    var mirrorsXForBlack: Bool = false
    /// 0 means unlimited for sliding movement.
    var maxDistance: Int = 0
    /// Optional custom color in #RRGGBBAA format.
    var customColorHex: String? = nil
    /// Imported artwork, stored as Base64 so saved pieces remain self-contained.
    var artworkBase64: String? = nil
    var artworkMimeType: String? = nil
    var showsOutline: Bool = false
    var usesTeamColor: Bool = false
    var usesCustomTeamColor: Bool = false
    var customTeamColorHex: String? = nil
    /// Promotion choices: standard:<name> or custom:<UUID>.
    var promotionTargets: [String] = []
    var isStandardPawn: Bool = false
    /// Captures by jumping over an adjacent enemy piece to the empty square beyond.
    var usesCheckersCapture: Bool = false
    /// Allows the same piece to continue capturing after a checkers-style jump.
    var allowsChainCapture: Bool = false
    /// Independent custom team colors for each side.
    var customTeamWhiteColorHex: String? = nil
    var customTeamBlackColorHex: String? = nil
    var specialAttackBlocks: [SpecialAttackBlock] = []
    /// Royal pieces must remain safe; the side loses by checkmate, not by capture.
    var isRoyalTarget: Bool = false
    /// Allows this custom piece to participate as either the castling royal piece or rook.
    var canCastle: Bool = false
    /// Extra opening-only movement vectors. Each is available once per individual piece.
    var firstSpecialMovesEnabled: Bool = false
    var firstSpecialMoves: [MovementVector] = []

    private enum CodingKeys: String, CodingKey {
        case id, name, symbol, movementKind, vectors, captureVectors, canCapture, canMoveToEmpty, shape, color, mirrorsForBlack, mirrorsXForBlack, maxDistance, customColorHex, artworkBase64, artworkMimeType, showsOutline, usesTeamColor, usesCustomTeamColor, customTeamColorHex, promotionTargets, isStandardPawn, usesCheckersCapture, allowsChainCapture, customTeamWhiteColorHex, customTeamBlackColorHex, specialAttackBlocks, isRoyalTarget, canCastle, firstSpecialMovesEnabled, firstSpecialMoves
    }

    init(id: UUID = UUID(), name: String, symbol: String, movementKind: MovementKind,
         vectors: [MovementVector], captureVectors: [MovementVector]? = nil,
         canCapture: Bool = true, canMoveToEmpty: Bool = true,
         shape: PieceShape = .glyph, color: PieceColor = .blue,
         mirrorsForBlack: Bool = false, mirrorsXForBlack: Bool = false,
         maxDistance: Int = 0, customColorHex: String? = nil, artworkBase64: String? = nil, artworkMimeType: String? = nil,
         showsOutline: Bool = false, usesTeamColor: Bool = false, usesCustomTeamColor: Bool = false, customTeamColorHex: String? = nil, promotionTargets: [String] = [], isStandardPawn: Bool = false, usesCheckersCapture: Bool = false, allowsChainCapture: Bool = false, customTeamWhiteColorHex: String? = nil, customTeamBlackColorHex: String? = nil, specialAttackBlocks: [SpecialAttackBlock] = [], isRoyalTarget: Bool = false, canCastle: Bool = false, firstSpecialMovesEnabled: Bool = false, firstSpecialMoves: [MovementVector] = []) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.movementKind = movementKind
        self.vectors = vectors
        self.captureVectors = captureVectors
        self.canCapture = canCapture
        self.canMoveToEmpty = canMoveToEmpty
        self.shape = shape
        self.color = color
        self.mirrorsForBlack = mirrorsForBlack
        self.mirrorsXForBlack = mirrorsXForBlack
        self.maxDistance = max(0, min(20, maxDistance))
        self.customColorHex = customColorHex
        self.artworkBase64 = artworkBase64
        self.artworkMimeType = artworkMimeType
        self.showsOutline = showsOutline
        self.usesTeamColor = usesTeamColor
        self.usesCustomTeamColor = usesCustomTeamColor
        self.customTeamColorHex = customTeamColorHex
        self.promotionTargets = promotionTargets
        self.isStandardPawn = isStandardPawn
        self.usesCheckersCapture = usesCheckersCapture
        self.allowsChainCapture = allowsChainCapture
        self.customTeamWhiteColorHex = customTeamWhiteColorHex
        self.customTeamBlackColorHex = customTeamBlackColorHex
        self.specialAttackBlocks = specialAttackBlocks
        self.isRoyalTarget = isRoyalTarget
        self.canCastle = canCastle
        self.firstSpecialMovesEnabled = firstSpecialMovesEnabled
        self.firstSpecialMoves = firstSpecialMoves
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try values.decode(String.self, forKey: .name)
        symbol = try values.decode(String.self, forKey: .symbol)
        movementKind = try values.decode(MovementKind.self, forKey: .movementKind)
        vectors = try values.decode([MovementVector].self, forKey: .vectors)
        captureVectors = try values.decodeIfPresent([MovementVector].self, forKey: .captureVectors)
        canCapture = try values.decodeIfPresent(Bool.self, forKey: .canCapture) ?? true
        canMoveToEmpty = try values.decodeIfPresent(Bool.self, forKey: .canMoveToEmpty) ?? true
        shape = try values.decodeIfPresent(PieceShape.self, forKey: .shape) ?? .glyph
        color = try values.decodeIfPresent(PieceColor.self, forKey: .color) ?? .blue
        mirrorsForBlack = try values.decodeIfPresent(Bool.self, forKey: .mirrorsForBlack) ?? false
        mirrorsXForBlack = try values.decodeIfPresent(Bool.self, forKey: .mirrorsXForBlack) ?? false
        maxDistance = max(0, min(20, try values.decodeIfPresent(Int.self, forKey: .maxDistance) ?? 0))
        customColorHex = try values.decodeIfPresent(String.self, forKey: .customColorHex)
        artworkBase64 = try values.decodeIfPresent(String.self, forKey: .artworkBase64)
        artworkMimeType = try values.decodeIfPresent(String.self, forKey: .artworkMimeType)
        showsOutline = try values.decodeIfPresent(Bool.self, forKey: .showsOutline) ?? false
        usesTeamColor = try values.decodeIfPresent(Bool.self, forKey: .usesTeamColor) ?? false
        usesCustomTeamColor = try values.decodeIfPresent(Bool.self, forKey: .usesCustomTeamColor) ?? false
        customTeamColorHex = try values.decodeIfPresent(String.self, forKey: .customTeamColorHex)
        promotionTargets = try values.decodeIfPresent([String].self, forKey: .promotionTargets) ?? []
        isStandardPawn = try values.decodeIfPresent(Bool.self, forKey: .isStandardPawn) ?? (name.lowercased() == "pawn" && shape == .glyph)
        usesCheckersCapture = try values.decodeIfPresent(Bool.self, forKey: .usesCheckersCapture) ?? false
        allowsChainCapture = try values.decodeIfPresent(Bool.self, forKey: .allowsChainCapture) ?? false
        customTeamWhiteColorHex = try values.decodeIfPresent(String.self, forKey: .customTeamWhiteColorHex)
        customTeamBlackColorHex = try values.decodeIfPresent(String.self, forKey: .customTeamBlackColorHex)
        specialAttackBlocks = try values.decodeIfPresent([SpecialAttackBlock].self, forKey: .specialAttackBlocks) ?? []
        isRoyalTarget = try values.decodeIfPresent(Bool.self, forKey: .isRoyalTarget) ?? (name.lowercased() == "king")
        canCastle = try values.decodeIfPresent(Bool.self, forKey: .canCastle) ?? (name.lowercased() == "king" || name.lowercased() == "rook")
        firstSpecialMovesEnabled = try values.decodeIfPresent(Bool.self, forKey: .firstSpecialMovesEnabled) ?? false
        firstSpecialMoves = try values.decodeIfPresent([MovementVector].self, forKey: .firstSpecialMoves) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(name, forKey: .name)
        try values.encode(symbol, forKey: .symbol)
        try values.encode(movementKind, forKey: .movementKind)
        try values.encode(vectors, forKey: .vectors)
        try values.encodeIfPresent(captureVectors, forKey: .captureVectors)
        try values.encode(canCapture, forKey: .canCapture)
        try values.encode(canMoveToEmpty, forKey: .canMoveToEmpty)
        try values.encode(shape, forKey: .shape)
        try values.encode(color, forKey: .color)
        try values.encode(mirrorsForBlack, forKey: .mirrorsForBlack)
        try values.encode(mirrorsXForBlack, forKey: .mirrorsXForBlack)
        try values.encode(maxDistance, forKey: .maxDistance)
        try values.encodeIfPresent(customColorHex, forKey: .customColorHex)
        try values.encodeIfPresent(artworkBase64, forKey: .artworkBase64)
        try values.encodeIfPresent(artworkMimeType, forKey: .artworkMimeType)
        try values.encode(showsOutline, forKey: .showsOutline)
        try values.encode(usesTeamColor, forKey: .usesTeamColor)
        try values.encode(usesCustomTeamColor, forKey: .usesCustomTeamColor)
        try values.encodeIfPresent(customTeamColorHex, forKey: .customTeamColorHex)
        try values.encode(promotionTargets, forKey: .promotionTargets)
        try values.encode(isStandardPawn, forKey: .isStandardPawn)
        try values.encode(usesCheckersCapture, forKey: .usesCheckersCapture)
        try values.encode(allowsChainCapture, forKey: .allowsChainCapture)
        try values.encodeIfPresent(customTeamWhiteColorHex, forKey: .customTeamWhiteColorHex)
        try values.encodeIfPresent(customTeamBlackColorHex, forKey: .customTeamBlackColorHex)
        try values.encode(specialAttackBlocks, forKey: .specialAttackBlocks)
        try values.encode(isRoyalTarget, forKey: .isRoyalTarget)
        try values.encode(canCastle, forKey: .canCastle)
        try values.encode(firstSpecialMovesEnabled, forKey: .firstSpecialMovesEnabled)
        try values.encode(firstSpecialMoves, forKey: .firstSpecialMoves)
    }

    static let examples: [PieceDefinition] = [
        PieceDefinition(name: "Leaper", symbol: "✦", movementKind: .jump,
                        vectors: [MovementVector(file: 2, rank: 1), MovementVector(file: 1, rank: 2),
                                  MovementVector(file: -1, rank: 2), MovementVector(file: -2, rank: 1),
                                  MovementVector(file: -2, rank: -1), MovementVector(file: -1, rank: -2),
                                  MovementVector(file: 1, rank: -2), MovementVector(file: 2, rank: -1)],
                        shape: .star, color: .purple),
        PieceDefinition(name: "Tower", symbol: "⬟", movementKind: .slide,
                        vectors: [MovementVector(file: 1, rank: 0), MovementVector(file: -1, rank: 0),
                                  MovementVector(file: 0, rank: 1), MovementVector(file: 0, rank: -1)],
                        shape: .hexagon, color: .teal)
    ]
}

struct BoardPiece: Identifiable, Codable, Hashable {
    var id = UUID()
    var definition: PieceDefinition
    var side: PieceSide
    var hasMoved: Bool = false
    var usedFirstSpecialMoveIDs: Set<UUID> = []

    private enum CodingKeys: String, CodingKey { case id, definition, side, hasMoved, usedFirstSpecialMoveIDs }

    init(id: UUID = UUID(), definition: PieceDefinition, side: PieceSide, hasMoved: Bool = false, usedFirstSpecialMoveIDs: Set<UUID> = []) {
        self.id = id
        self.definition = definition
        self.side = side
        self.hasMoved = hasMoved
        self.usedFirstSpecialMoveIDs = usedFirstSpecialMoveIDs
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        definition = try values.decode(PieceDefinition.self, forKey: .definition)
        side = try values.decode(PieceSide.self, forKey: .side)
        hasMoved = try values.decodeIfPresent(Bool.self, forKey: .hasMoved) ?? false
        usedFirstSpecialMoveIDs = try values.decodeIfPresent(Set<UUID>.self, forKey: .usedFirstSpecialMoveIDs) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(definition, forKey: .definition)
        try values.encode(side, forKey: .side)
        try values.encode(hasMoved, forKey: .hasMoved)
        try values.encode(usedFirstSpecialMoveIDs, forKey: .usedFirstSpecialMoveIDs)
    }
}


struct BoardPreset: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var width: Int
    var height: Int
    var squares: [BoardPiece?]
}
