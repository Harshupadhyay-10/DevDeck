import SwiftUI

/// The deck screen, shared between the iOS app and the macOS companion's
/// live preview so both render it identically. With widgets, the deck
/// has two pages, buttons and widgets, that the phone swipes between, so
/// the buttons never sit below the fold.
public struct DeckGridView: View {
    public enum Page: Hashable, Sendable {
        case buttons
        case widgets
    }

    private let actions: [DeckAction]
    private let widgets: [DeckWidget]
    private let widgetsFirst: Bool
    private let externalPage: Binding<Page>?
    private let projects: [DeckProject]
    private let activeProjectID: String?
    private let onTap: (DeckAction) -> Void
    private let onSelectProject: (DeckProject) -> Void

    @State private var internalPage: Page?

    private let columns = [
        GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 16)
    ]

    /// - Parameters:
    ///   - page: Drives the shown page from outside, as the Mac preview
    ///     does; otherwise the view tracks it itself.
    ///   - projects: The Mac's project folders. With more than one, the
    ///     deck leads with a tile for switching the active one.
    public init(
        actions: [DeckAction],
        widgets: [DeckWidget] = [],
        widgetsFirst: Bool = false,
        page: Binding<Page>? = nil,
        projects: [DeckProject] = [],
        activeProjectID: String? = nil,
        onTap: @escaping (DeckAction) -> Void = { _ in },
        onSelectProject: @escaping (DeckProject) -> Void = { _ in }
    ) {
        self.actions = actions
        self.widgets = widgets.filter { $0.kind != .unsupported }
        self.widgetsFirst = widgetsFirst
        self.externalPage = page
        self.projects = projects
        self.activeProjectID = activeProjectID
        self.onTap = onTap
        self.onSelectProject = onSelectProject
    }

    private var pages: [Page] {
        if widgets.isEmpty { return [.buttons] }
        return widgetsFirst ? [.widgets, .buttons] : [.buttons, .widgets]
    }

    private var selection: Binding<Page> {
        if let externalPage {
            return Binding(
                get: { pages.contains(externalPage.wrappedValue) ? externalPage.wrappedValue : pages[0] },
                set: { externalPage.wrappedValue = $0 }
            )
        }
        return Binding(
            get: { internalPage.flatMap { pages.contains($0) ? $0 : nil } ?? pages[0] },
            set: { internalPage = $0 }
        )
    }

    public var body: some View {
        if pages.count == 1 {
            buttonsPage
        } else {
            #if os(iOS)
            TabView(selection: selection) {
                ForEach(pages, id: \.self) { page in
                    content(for: page)
                        .tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .interactive))
            #else
            // macOS has no paging TabView; the preview shows one page
            // with the same dots the phone draws.
            content(for: selection.wrappedValue)
                .overlay(alignment: .bottom) {
                    PageDots(count: pages.count, index: pages.firstIndex(of: selection.wrappedValue) ?? 0)
                        .padding(.bottom, 6)
                }
            #endif
        }
    }

    @ViewBuilder
    private func content(for page: Page) -> some View {
        switch page {
        case .buttons: buttonsPage
        case .widgets: widgetsPage
        }
    }

    private var hasDots: Bool { pages.count > 1 }

    private var buttonsPage: some View {
        PageScroller {
            LazyVGrid(columns: columns, spacing: 16) {
                if projects.count > 1 {
                    ProjectTile(projects: projects, activeProjectID: activeProjectID, onSelect: onSelectProject)
                }
                ForEach(actions) { action in
                    DeckButton(action: action) {
                        onTap(action)
                    }
                }
            }
            .padding(16)
            .padding(.bottom, hasDots ? 24 : 0)
        }
    }

    private var widgetsPage: some View {
        PageScroller {
            DeckWidgetsSection(widgets: widgets)
                .padding(16)
                .padding(.bottom, 24)
        }
    }
}

/// Scrolls a page on the phone. On macOS the grid only appears in the
/// non-interactive, scaled-down phone preview, where a real NSScrollView
/// gets hit-tested as the pointer moves and can loop window layout until
/// AppKit throws, so the page is drawn from the top and clipped instead.
private struct PageScroller<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        #if os(iOS)
        ScrollView {
            content
        }
        .scrollBounceBehavior(.basedOnSize)
        #else
        // An overlay on a space-filling view keeps a page taller than the
        // screen pinned to the top instead of centered and cut off at
        // both ends.
        Color.clear
            .overlay(alignment: .top) { content }
            .clipped()
        #endif
    }
}

/// The page indicator as iOS draws it with an interactive background.
private struct PageDots: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: 9) {
            ForEach(0..<count, id: \.self) { dot in
                Circle()
                    .fill(.white.opacity(dot == index ? 1 : 0.35))
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.black.opacity(0.35), in: .capsule)
    }
}

/// Switches which of the Mac's project folders the buttons run in. Shows
/// the active project's name, and lists the others to pick from.
private struct ProjectTile: View {
    let projects: [DeckProject]
    let activeProjectID: String?
    let onSelect: (DeckProject) -> Void

    private var activeName: String {
        projects.first { $0.id == activeProjectID }?.name ?? "No Project"
    }

    var body: some View {
        #if os(iOS)
        Menu {
            ForEach(projects) { project in
                Button {
                    onSelect(project)
                } label: {
                    if project.id == activeProjectID {
                        Label(project.name, systemImage: "checkmark")
                    } else {
                        Text(project.name)
                    }
                }
            }
        } label: {
            label
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.roundedRectangle(radius: DeckButton.cornerRadius))
        .accessibilityLabel("Project, \(activeName)")
        .accessibilityHint("Chooses the folder the buttons run in.")
        #else
        label
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassEffect(.regular, in: .rect(cornerRadius: DeckButton.cornerRadius))
        #endif
    }

    private var label: some View {
        VStack(spacing: 6) {
            Image(systemName: "folder")
                .font(.system(size: 32, weight: .medium))
                .frame(height: 36)
            Text(activeName)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Text("Project")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .aspectRatio(1, contentMode: .fit)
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

    /// Tiles are rounded squares, like app icons, rather than capsules.
    static let cornerRadius: CGFloat = 28

    #if os(macOS)
    // On macOS this grid only appears in the phone preview. Mac glass
    // buttons look and dim differently, so draw what iOS draws instead:
    // a tile of glass with the default button padding, or a tinted tile
    // with a white label when prominent.
    @ViewBuilder
    private var glassButton: some View {
        let padded = label
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        if action.isDestructive {
            // Glass greys out in background Mac windows, so the prominent
            // tile is a plain filled one.
            padded
                .foregroundStyle(.white)
                .background(tint.opacity(0.9), in: .rect(cornerRadius: Self.cornerRadius))
        } else {
            padded
                .glassEffect(.regular.tint(tint.opacity(0.18)), in: .rect(cornerRadius: Self.cornerRadius))
        }
    }
    #else
    @ViewBuilder
    private var glassButton: some View {
        if action.isDestructive {
            Button(action: tap) { label }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.roundedRectangle(radius: Self.cornerRadius))
                .tint(tint)
        } else {
            Button(action: tap) { label }
                .buttonStyle(.glass(.regular.tint(tint.opacity(0.18))))
                .buttonBorderShape(.roundedRectangle(radius: Self.cornerRadius))
        }
    }
    #endif

    @State private var taps = 0

    private func tap() {
        taps += 1
        onTap()
    }

    private var solidButton: some View {
        Button(action: tap) {
            label.foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .background(solidBackground)
        .clipShape(.rect(cornerRadius: Self.cornerRadius))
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

    /// Glass tiles show the icon in the tile's color and the title in
    /// white; prominent and solid tiles are white throughout.
    private var isPlainGlass: Bool { action.style.material == .glass && !action.isDestructive }

    private var label: some View {
        VStack(spacing: 12) {
            Image(systemName: action.systemImage)
                .font(.system(size: 32, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                // Lifted a little toward white so darker tints such as
                // indigo stay readable on the dark deck.
                .foregroundStyle(isPlainGlass ? AnyShapeStyle(tint.mix(with: .white, by: 0.25)) : AnyShapeStyle(.white))
                .frame(height: 36)
                .symbolEffect(.bounce, value: taps)
            Text(action.title)
                .font(Self.titleFont)
                .foregroundStyle(isPlainGlass ? AnyShapeStyle(.primary) : AnyShapeStyle(.white))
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
