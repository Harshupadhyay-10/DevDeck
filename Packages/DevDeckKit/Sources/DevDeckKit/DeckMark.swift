import SwiftUI

/// The DevDeck mark drawn in SwiftUI: two overlapping keys with a prompt
/// glyph, matching the app icon and launch screen artwork. Drawing it
/// here rather than using an image lets the intro animate each part.
///
/// Geometry uses the artwork's own units (624 by 684) so it lines up
/// exactly with the launch screen image at the same height.
public struct DeckMark: View {
    public static let violet = Color(red: 0.557, green: 0.424, blue: 1.0)
    public static let blue = Color(red: 0.184, green: 0.525, blue: 1.0)

    private let height: CGFloat
    private let pressed: Bool
    private let spread: CGFloat
    private let showsCursor: Bool

    /// - Parameters:
    ///   - height: Rendered height in points.
    ///   - pressed: Shrinks the front key as if it were pressed.
    ///   - spread: Moves the back key further out, from 0 (artwork) up.
    ///   - showsCursor: Shows the underscore cursor of the prompt.
    public init(height: CGFloat, pressed: Bool = false, spread: CGFloat = 0, showsCursor: Bool = true) {
        self.height = height
        self.pressed = pressed
        self.spread = spread
        self.showsCursor = showsCursor
    }

    public var body: some View {
        let s = height / 684
        let key = 520 * s
        let radius = 134 * s
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: radius)
                .fill(Self.violet.opacity(0.85))
                .frame(width: key, height: key)
                .offset(x: -60 * spread * s, y: -60 * spread * s)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: radius)
                    .fill(Self.blue)
                PromptGlyph(scale: s, showsCursor: showsCursor)
            }
            .frame(width: key, height: key)
            .scaleEffect(pressed ? 0.88 : 1)
            .offset(x: 104 * s, y: 164 * s)
        }
        .frame(width: 624 * s, height: 684 * s, alignment: .topLeading)
        .accessibilityHidden(true)
    }
}

/// The ">_" prompt on the front key, in the front key's own coordinates.
private struct PromptGlyph: View {
    let scale: CGFloat
    let showsCursor: Bool

    var body: some View {
        let s = scale
        let style = StrokeStyle(lineWidth: 54 * s, lineCap: .round, lineJoin: .round)
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: 152 * s, y: 174 * s))
                path.addLine(to: CGPoint(x: 242 * s, y: 260 * s))
                path.addLine(to: CGPoint(x: 152 * s, y: 346 * s))
            }
            .stroke(.white, style: style)

            Path { path in
                path.move(to: CGPoint(x: 290 * s, y: 346 * s))
                path.addLine(to: CGPoint(x: 388 * s, y: 346 * s))
            }
            .stroke(.white, style: style)
            .opacity(showsCursor ? 1 : 0)
        }
    }
}

#Preview {
    DeckMark(height: 196)
        .padding()
        .background(Color(red: 0.071, green: 0.086, blue: 0.208))
}
