//
//  PhonePreview.swift
//  DevDeckMac
//
//  Created by Harsh Upadhyay on 24/10/2026.
//

import DevDeckKit
import SwiftUI

/// A non-interactive mockup of the deck exactly as the paired phone
/// shows it. The screen is laid out at the phone's real size in points
/// and then scaled down as a whole, so the grid gets the same width,
/// column count and tile size as on the phone. The phone re-syncs when
/// it rotates, and the preview animates to the new orientation.
/// The navigation bar is hand-drawn rather than a real NavigationStack,
/// since nesting one this deeply breaks the grid's adaptive layout.
struct PhonePreview: View {
    let actions: [DeckAction]
    var background: TileStyle.Background = .none
    var screen: DeviceScreenInfo?
    var layout: DeckLayout = .default
    var projects: [DeckProject] = []
    var activeProjectID: String?

    @State private var previewPage: DeckGridView.Page?

    /// The page shown when the phone opens the deck.
    private var firstPage: DeckGridView.Page { layout.widgetsFirst ? .widgets : .buttons }
    private var pageBinding: Binding<DeckGridView.Page> {
        Binding(get: { previewPage ?? firstPage }, set: { previewPage = $0 })
    }

    /// iPhone 17 Pro in landscape, shown until a phone has synced its size.
    private static let fallbackSize = CGSize(width: 874, height: 402)
    private static let bezel: CGFloat = 12

    private var screenSize: CGSize {
        guard let screen, screen.widthPoints > 0, screen.heightPoints > 0 else {
            return Self.fallbackSize
        }
        return CGSize(width: screen.widthPoints, height: screen.heightPoints)
    }

    private var isLandscape: Bool { screenSize.width > screenSize.height }

    /// Phones are about 2.17:1; iPads are at most about 1.6:1.
    private var isPhone: Bool {
        let long = max(screenSize.width, screenSize.height)
        let short = min(screenSize.width, screenSize.height)
        return long / short > 1.9
    }

    /// Only the screen size is synced, so the safe areas are the usual
    /// values for a current iPhone with a Dynamic Island, or an iPad.
    private var safeArea: EdgeInsets {
        switch (isPhone, isLandscape) {
        case (true, true): EdgeInsets(top: 0, leading: 62, bottom: 21, trailing: 62)
        case (true, false): EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0)
        default: EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0)
        }
    }

    private var screenCornerRadius: CGFloat { isPhone ? 55 : 18 }

    private var deviceSize: CGSize {
        CGSize(width: screenSize.width + Self.bezel * 2, height: screenSize.height + Self.bezel * 2)
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Preview")
                .font(.headline)
                .foregroundStyle(.secondary)

            GeometryReader { proxy in
                let scale = min(
                    proxy.size.width / deviceSize.width,
                    proxy.size.height / deviceSize.height
                )
                device
                    .scaleEffect(scale)
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .aspectRatio(deviceSize.width / deviceSize.height, contentMode: .fit)
            .frame(maxWidth: isLandscape ? 620 : 300)

            if !layout.widgets.isEmpty {
                Picker("Page", selection: pageBinding) {
                    Text("Buttons").tag(DeckGridView.Page.buttons)
                    Text("Widgets").tag(DeckGridView.Page.widgets)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .accessibilityLabel("Preview page")
            }

            Label("Follows your phone as you rotate it. DevDeck is designed to be used in landscape.", systemImage: "rotate.right")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .animation(.spring(duration: 0.55, bounce: 0.12), value: screenSize)
    }

    /// The device at full size in points; the caller scales it down.
    private var device: some View {
        phoneScreen
            .frame(width: screenSize.width, height: screenSize.height)
            .clipShape(RoundedRectangle(cornerRadius: screenCornerRadius, style: .continuous))
            .overlay { if isPhone { dynamicIsland } }
            .padding(Self.bezel)
            .background(
                RoundedRectangle(cornerRadius: screenCornerRadius + Self.bezel, style: .continuous)
                    .fill(.black)
            )
            .overlay(
                RoundedRectangle(cornerRadius: screenCornerRadius + Self.bezel, style: .continuous)
                    .strokeBorder(.gray.opacity(0.45), lineWidth: 3)
            )
            .shadow(color: .black.opacity(0.3), radius: 24, y: 12)
            .frame(width: deviceSize.width, height: deviceSize.height)
    }

    /// The deck is always dark on the phone, so the preview is too.
    private var phoneScreen: some View {
        ZStack {
            Color.black
            DeckBackgroundView(background)
            VStack(spacing: 0) {
                if !layout.kiosk.isEnabled {
                    navigationBar
                }
                DeckGridView(
                    actions: actions,
                    widgets: layout.widgets,
                    widgetsFirst: layout.widgetsFirst,
                    page: pageBinding,
                    projects: projects,
                    activeProjectID: activeProjectID
                )
                .allowsHitTesting(false)
            }
            .padding(safeArea)

            if isPhone && !isLandscape && !(layout.kiosk.isEnabled && layout.kiosk.hidesStatusBar) {
                statusBar
            }
        }
        .environment(\.colorScheme, .dark)
    }

    /// The portrait status bar, which iOS hides on a landscape iPhone.
    private var statusBar: some View {
        HStack {
            Text("9:41")
                .font(.system(size: 17, weight: .semibold))
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "cellularbars")
                Image(systemName: "wifi")
                Image(systemName: "battery.100percent")
            }
            .font(.system(size: 15, weight: .semibold))
        }
        .padding(.horizontal, 34)
        .frame(height: 54)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    /// The deck's navigation bar as iOS draws it: an inline title with
    /// the toolbar buttons grouped in one glass capsule.
    private var navigationBar: some View {
        ZStack {
            Text("DevDeck")
                .font(.system(size: 17, weight: .semibold))
            HStack {
                Spacer()
                toolbarButtons
            }
        }
        .frame(height: 52)
        .padding(.horizontal, 16)
    }

    private var toolbarButtons: some View {
        HStack(spacing: 30) {
            Image(systemName: "arrow.clockwise")
            Image(systemName: "wifi")
        }
        .font(.system(size: 19, weight: .medium))
        .padding(.horizontal, 18)
        .frame(height: 44)
        .glassEffect(.regular, in: .capsule)
    }

    /// Drawn on the leading edge in landscape, since the phone's actual
    /// landscape direction is not synced.
    private var dynamicIsland: some View {
        Capsule()
            .fill(.black)
            .frame(width: isLandscape ? 37 : 126, height: isLandscape ? 126 : 37)
            .padding(isLandscape ? .leading : .top, 11)
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: isLandscape ? .leading : .top
            )
    }
}

#Preview("Landscape") {
    PhonePreview(actions: DeckAction.previewActions)
        .frame(width: 700, height: 500)
}

#Preview("Portrait") {
    PhonePreview(
        actions: DeckAction.previewActions,
        screen: DeviceScreenInfo(widthPoints: 402, heightPoints: 874)
    )
    .frame(width: 500, height: 800)
}
