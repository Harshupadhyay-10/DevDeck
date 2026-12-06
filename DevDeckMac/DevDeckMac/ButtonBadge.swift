//
//  ButtonBadge.swift
//  DevDeckMac
//

import DevDeckKit
import SwiftUI

/// A button's icon on a small tile in its color, as used in the sidebar
/// and the default button list.
struct ButtonBadge: View {
    let action: DeckAction
    var size: CGFloat = 28

    private var tint: Color {
        action.style.tintColor?.color ?? (action.isDestructive ? .red : .blue)
    }

    var body: some View {
        Image(systemName: action.systemImage)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(tint.gradient, in: .rect(cornerRadius: size * 0.28))
            .accessibilityHidden(true)
    }
}
