import SwiftUI

/// Renders the deck-wide background behind the grid of tiles. Shared by
/// the iOS app and the macOS companion's live preview so both show the
/// same backdrop.
public struct DeckBackgroundView: View {
    private let background: TileStyle.Background

    public init(_ background: TileStyle.Background) {
        self.background = background
    }

    public var body: some View {
        switch background {
        case .none:
            DeckBackdrop()
        case .color(let tileColor):
            tileColor.color
        case .image(let data):
            if let image = decodedImage(data) {
                image.resizable().scaledToFill()
            } else {
                Color.clear
            }
        }
    }
}

/// DevDeck's own backdrop: deep navy with soft blue and violet light, so
/// the glass tiles have color to refract instead of a flat page. Drawn
/// once, with no animation, so a kiosk costs nothing to keep on.
struct DeckBackdrop: View {
    private static let navy = Color(red: 0.051, green: 0.063, blue: 0.161)
    private static let midnight = Color(red: 0.086, green: 0.106, blue: 0.271)
    private static let blue = Color(red: 0.184, green: 0.525, blue: 1.0)
    private static let violet = Color(red: 0.557, green: 0.424, blue: 1.0)

    var body: some View {
        MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.5], [0.6, 0.45], [1, 0.5],
                [0, 1], [0.5, 1], [1, 1],
            ],
            colors: [
                Self.midnight, Self.navy, Self.violet.mix(with: Self.navy, by: 0.55),
                Self.blue.mix(with: Self.navy, by: 0.6), Self.navy, Self.midnight,
                Self.navy, Self.violet.mix(with: Self.navy, by: 0.7), Self.blue.mix(with: Self.navy, by: 0.5),
            ]
        )
    }
}
