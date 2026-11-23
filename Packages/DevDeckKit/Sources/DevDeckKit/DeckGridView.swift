import SwiftUI

/// The grid of deck buttons, shared between the iOS app and the macOS
/// companion's live preview so both render the deck identically.
public struct DeckGridView: View {
    private let actions: [DeckAction]
    private let widgets: [DeckWidget]
    private let onTap: (DeckAction) -> Void

    private let columns = [
        GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 16)
    ]

    public init(
        actions: [DeckAction],
        widgets: [DeckWidget] = [],
        onTap: @escaping (DeckAction) -> Void = { _ in }
    ) {
        self.actions = actions
        self.widgets = widgets
        self.onTap = onTap
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if !widgets.isEmpty {
                    DeckWidgetsSection(widgets: widgets)
                }
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(actions) { action in
                        DeckButton(action: action) {
                            onTap(action)
                        }
                    }
                }
            }
            .padding(16)
        }
    }
}

private struct DeckButton: View {
    let action: DeckAction
    let onTap: () -> Void

    private var tint: Color {
        action.style.tintColor?.color ?? (action.isDestructive ? .red : Self.defaultTint)
    }

    // The iOS app's accent is system blue. On macOS the accent follows the
    // Mac's own setting and greys out in background windows, so the phone
    // preview uses system blue directly to match the phone.
    #if os(macOS)
    private static let defaultTint = Color.blue
    #else
    private static let defaultTint = Color.accentColor
    #endif

    var body: some View {
        switch action.style.material {
        case .glass:
            glassButton
        case .solid:
            solidButton
        }
    }

    #if os(macOS)
    // On macOS this grid only appears in the phone preview. Mac glass
    // buttons look and dim differently, so draw what iOS draws instead:
    // a capsule of glass with the default button padding, the label in
    // the tint, or a tinted capsule with a white label when prominent.
    @ViewBuilder
    private var glassButton: some View {
        let padded = label
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
        if action.isDestructive {
            // Glass greys out in background Mac windows, so the prominent
            // tile is a plain filled capsule.
            padded
                .foregroundStyle(.white)
                .background(tint.opacity(0.9), in: .capsule)
        } else {
            padded
                .foregroundStyle(tint)
                .glassEffect(.regular, in: .capsule)
        }
    }
    #else
    @ViewBuilder
    private var glassButton: some View {
        if action.isDestructive {
            Button(action: onTap) { label }
                .buttonStyle(.glassProminent)
                .tint(tint)
        } else {
            Button(action: onTap) { label }
                .buttonStyle(.glass)
                .tint(tint)
        }
    }
    #endif

    private var solidButton: some View {
        Button(action: onTap) {
            label.foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .background(solidBackground)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var solidBackground: some View {
        switch action.style.background {
        case .none:
            tint
        case .color(let tileColor):
            tileColor.color
        case .image(let data):
            if let image = decodedImage(data) {
                image.resizable().scaledToFill()
            } else {
                tint
            }
        }
    }

    private var label: some View {
        VStack(spacing: 12) {
            Image(systemName: action.systemImage)
                .font(.system(size: 32, weight: .medium))
                .frame(height: 36)
            Text(action.title)
                .font(Self.titleFont)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(1, contentMode: .fit)
    }

    // On macOS this grid only appears in the phone preview, where text
    // must match the phone's 15 pt subheadline rather than the Mac's 11 pt.
    #if os(macOS)
    private static let titleFont = Font.system(size: 15, weight: .medium)
    #else
    private static let titleFont = Font.subheadline.weight(.medium)
    #endif
}

#Preview {
    DeckGridView(actions: DeckAction.previewActions)
}
