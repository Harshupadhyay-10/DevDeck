//
//  KioskView.swift
//  DevDeckIOS
//

import DevDeckKit
import SwiftUI

/// The phone as a bedside or desk display, like StandBy: a large clock
/// and date beside the other widgets, with the buttons one swipe away.
struct KioskView: View {
    let widgets: [DeckWidget]
    let buttons: DeckGridView

    private enum Page: Hashable {
        case dashboard
        case buttons
    }

    @State private var page = Page.dashboard

    /// Everything but the clock and date, which the dashboard draws large.
    private var sideWidgets: [DeckWidget] {
        widgets.filter { $0.kind != .clock && $0.kind != .date && $0.kind != .unsupported }
    }

    private var clock: DeckWidget? { widgets.first { $0.kind == .clock } }

    var body: some View {
        TabView(selection: $page) {
            dashboard
                .tag(Page.dashboard)
            buttons
                .tag(Page.buttons)
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .indexViewStyle(.page(backgroundDisplayMode: .interactive))
    }

    private var dashboard: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
            let layout = landscape
                ? AnyLayout(HStackLayout(spacing: 24))
                : AnyLayout(VStackLayout(spacing: 24))
            layout {
                BigClock(widget: clock, landscape: landscape)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if !sideWidgets.isEmpty {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(sideWidgets) { widget in
                                DeckWidgetView(widget: widget)
                            }
                        }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(.hidden)
                    .frame(width: landscape ? proxy.size.width * 0.42 : nil)
                    .frame(maxHeight: landscape ? .infinity : proxy.size.height * 0.5)
                }
            }
            .padding(24)
            .padding(.bottom, 16)
        }
    }
}

/// The time and date, as large as the space allows.
private struct BigClock: View {
    let widget: DeckWidget?
    let landscape: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: landscape ? .leading : .center, spacing: 8) {
                Text(context.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(DeckMark.blue.mix(with: .white, by: 0.3))
                Text(time(context.date))
                    .font(.system(size: 200, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.2)
                    .contentTransition(.numericText())
                    .accessibilityLabel(context.date.formatted(date: .omitted, time: .shortened))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: landscape ? .leading : .center)
        }
    }

    private func time(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        let twentyFour = widget?.uses24HourTime ?? true
        let seconds = widget?.showsSeconds == true ? ":ss" : ""
        formatter.dateFormat = twentyFour ? "HH:mm\(seconds)" : "h:mm\(seconds)"
        return formatter.string(from: date)
    }
}
