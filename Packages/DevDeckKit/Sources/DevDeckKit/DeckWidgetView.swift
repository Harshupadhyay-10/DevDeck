import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// The widgets above the deck's buttons: large widgets take a full row,
/// regular ones share rows. Shared by the iOS app and the Mac preview.
struct DeckWidgetsSection: View {
    let widgets: [DeckWidget]

    // 130 points lets five regular widgets share one row on a landscape
    // iPhone, so the widgets page fits without scrolling.
    private let columns = [
        GridItem(.adaptive(minimum: 130, maximum: 360), spacing: 16)
    ]

    var body: some View {
        let shown = widgets.filter { $0.kind != .unsupported }
        let large = shown.filter { $0.size == .large }
        let regular = shown.filter { $0.size == .regular }
        VStack(spacing: 16) {
            ForEach(large) { widget in
                DeckWidgetView(widget: widget)
            }
            if !regular.isEmpty {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(regular) { widget in
                        DeckWidgetView(widget: widget)
                    }
                }
            }
        }
    }
}

/// Draws widgets that need the phone's own services (weather, Home). The
/// iOS app provides one; without it, as in the Mac preview, those widgets
/// show a stand-in. Compared by identity so SwiftUI can skip updates.
public struct DeckLiveWidgets: Equatable, Sendable {
    private let id = UUID()
    let render: @MainActor @Sendable (DeckWidget, Bool) -> AnyView

    public init(_ render: @escaping @MainActor @Sendable (_ widget: DeckWidget, _ isLarge: Bool) -> AnyView) {
        self.render = render
    }

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
}

extension EnvironmentValues {
    @Entry public var deckLiveWidgets: DeckLiveWidgets? = nil
    /// The Mac's active project, for the Home widget's fallback.
    @Entry public var deckProjectStatus: ProjectStatus? = nil
}

/// One widget card.
public struct DeckWidgetView: View {
    let widget: DeckWidget
    @Environment(\.deckLiveWidgets) private var liveWidgets
    @Environment(\.deckProjectStatus) private var projectStatus

    public init(widget: DeckWidget) {
        self.widget = widget
    }

    private var isLarge: Bool { widget.size == .large }

    public var body: some View {
        content
            .frame(maxWidth: .infinity, minHeight: isLarge ? 128 : 96)
            .padding(16)
            .glassEffect(.regular, in: .rect(cornerRadius: 28))
    }

    @ViewBuilder
    private var content: some View {
        switch widget.kind {
        case .clock:
            ClockWidget(widget: widget, isLarge: isLarge)
        case .date:
            DateWidget(isLarge: isLarge)
        case .countdown:
            CountdownWidget(widget: widget, isLarge: isLarge)
        case .stopwatch:
            StopwatchWidget(isLarge: isLarge)
        case .note:
            Text(widget.text.isEmpty ? " " : widget.text)
                .font(isLarge ? .title.weight(.semibold) : .title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .minimumScaleFactor(0.6)
        case .battery:
            BatteryWidget(isLarge: isLarge)
        case .weather:
            if let liveWidgets {
                liveWidgets.render(widget, isLarge)
            } else {
                WeatherStandIn(isLarge: isLarge)
            }
        case .home:
            if let liveWidgets {
                liveWidgets.render(widget, isLarge)
            } else {
                ProjectStatusView(status: projectStatus, isLarge: isLarge)
            }
        case .unsupported:
            EmptyView()
        }
    }
}

// MARK: Kinds

private struct ClockWidget: View {
    let widget: DeckWidget
    let isLarge: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Text(timeString(context.date))
                .font(.system(size: isLarge ? 76 : 40, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .contentTransition(.numericText())
                .accessibilityLabel(context.date.formatted(date: .omitted, time: .shortened))
        }
    }

    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        let seconds = widget.showsSeconds ? ":ss" : ""
        formatter.dateFormat = widget.uses24HourTime ? "HH:mm\(seconds)" : "h:mm\(seconds) a"
        return formatter.string(from: date)
    }
}

private struct DateWidget: View {
    let isLarge: Bool

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(spacing: 4) {
                Text(context.date.formatted(.dateTime.weekday(.wide)))
                    .font(isLarge ? .title3 : .subheadline)
                    .foregroundStyle(.secondary)
                Text(context.date.formatted(.dateTime.day().month(.wide)))
                    .font(isLarge ? .largeTitle.bold() : .title2.bold())
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
    }
}

private struct CountdownWidget: View {
    let widget: DeckWidget
    let isLarge: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(spacing: 6) {
                Text(widget.text.isEmpty ? "Countdown" : widget.text)
                    .font(isLarge ? .title3 : .subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(remaining(from: context.date))
                    .font(.system(size: isLarge ? 56 : 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
        }
    }

    private func remaining(from now: Date) -> String {
        guard let target = widget.targetDate else { return "--:--" }
        let total = Int(target.timeIntervalSince(now).rounded(.up))
        guard total > 0 else { return "Done" }
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60
        if days > 0 {
            return "\(days)d \(hours)h \(minutes)m"
        }
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }
}

/// Runs entirely on the phone; nothing is sent to the Mac.
private struct StopwatchWidget: View {
    let isLarge: Bool

    @State private var startedAt: Date?
    @State private var accumulated: TimeInterval = 0

    private var isRunning: Bool { startedAt != nil }

    var body: some View {
        VStack(spacing: 10) {
            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                Text(format(elapsed(at: context.date)))
                    .font(.system(size: isLarge ? 56 : 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            }
            HStack(spacing: 10) {
                Button(isRunning ? "Pause" : "Start", systemImage: isRunning ? "pause.fill" : "play.fill") {
                    if let startedAt {
                        accumulated += Date.now.timeIntervalSince(startedAt)
                        self.startedAt = nil
                    } else {
                        startedAt = .now
                    }
                }
                Button("Reset", systemImage: "arrow.counterclockwise") {
                    startedAt = nil
                    accumulated = 0
                }
                .disabled(!isRunning && accumulated == 0)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
            .controlSize(isLarge ? .large : .regular)
        }
    }

    private func elapsed(at now: Date) -> TimeInterval {
        accumulated + (startedAt.map { now.timeIntervalSince($0) } ?? 0)
    }

    private func format(_ interval: TimeInterval) -> String {
        let tenths = Int(interval * 10)
        let minutes = tenths / 600
        let seconds = (tenths / 10) % 60
        return String(format: "%d:%02d.%d", minutes, seconds, tenths % 10)
    }
}

private struct BatteryWidget: View {
    let isLarge: Bool

    #if os(iOS)
    @State private var level: Float = UIDevice.current.batteryLevel
    @State private var state: UIDevice.BatteryState = UIDevice.current.batteryState
    #endif

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: isLarge ? 44 : 30))
                .symbolRenderingMode(.hierarchical)
            Text(percentText)
                .font(isLarge ? .title.bold() : .title3.bold())
                .monospacedDigit()
        }
        #if os(iOS)
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)) { _ in refresh() }
        #endif
    }

    #if os(iOS)
    private func refresh() {
        level = UIDevice.current.batteryLevel
        state = UIDevice.current.batteryState
    }

    private var percentText: String {
        level < 0 ? "--%" : "\(Int((level * 100).rounded()))%"
    }

    private var symbol: String {
        if state == .charging || state == .full { return "battery.100percent.bolt" }
        switch level {
        case ..<0: return "battery.0percent"
        case ..<0.13: return "battery.0percent"
        case ..<0.38: return "battery.25percent"
        case ..<0.63: return "battery.50percent"
        case ..<0.88: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
    #else
    // The Mac preview cannot read the phone's battery; show a stand-in.
    private var percentText: String { "100%" }
    private var symbol: String { "battery.100percent" }
    #endif
}

// MARK: Weather and project status

/// The Mac preview cannot fetch the phone's weather; show the tile's shape.
private struct WeatherStandIn: View {
    let isLarge: Bool

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "cloud.sun.fill")
                .symbolRenderingMode(.multicolor)
                .font(.system(size: isLarge ? 44 : 30))
            Text("--\u{00B0}")
                .font(isLarge ? .title.bold() : .title3.bold())
            Text("Local weather on the phone")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

/// The Mac's active project at a glance: branch, uncommitted changes and
/// the last button result. Shown on the Home tile when there are no
/// lights to control.
public struct ProjectStatusView: View {
    let status: ProjectStatus?
    let isLarge: Bool

    public init(status: ProjectStatus?, isLarge: Bool) {
        self.status = status
        self.isLarge = isLarge
    }

    public var body: some View {
        if let status {
            VStack(alignment: .leading, spacing: 8) {
                Label(status.projectName, systemImage: "folder.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let branch = status.branch {
                    Label(branch, systemImage: "arrow.triangle.branch")
                        .font(isLarge ? .title2.bold() : .title3.bold())
                    Text(changesText(status.changedFiles))
                        .font(.subheadline)
                        .foregroundStyle(status.changedFiles == 0 ? .secondary : .primary)
                } else {
                    Text("Not a Git repository")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let last = status.lastAction {
                    Label {
                        Text("\(last.title) \(last.succeeded ? "succeeded" : "failed") \(last.finishedAt, style: .relative) ago")
                    } icon: {
                        Image(systemName: last.succeeded ? "checkmark" : "xmark")
                            .foregroundStyle(last.succeeded ? .green : .red)
                    }
                    .font(.footnote)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: isLarge ? 36 : 28))
                    .foregroundStyle(.secondary)
                Text("Add a project folder on your Mac to see its branch and changes here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func changesText(_ count: Int) -> String {
        switch count {
        case 0: "No uncommitted changes"
        case 1: "1 uncommitted change"
        default: "\(count) uncommitted changes"
        }
    }
}

#Preview {
    ScrollView {
        DeckWidgetsSection(widgets: [
            DeckWidget.new(.clock),
            DeckWidget.new(.date),
            DeckWidget.new(.countdown),
            DeckWidget.new(.stopwatch),
            DeckWidget.new(.note),
            DeckWidget.new(.battery),
            DeckWidget.new(.weather),
            DeckWidget.new(.home),
        ])
        .environment(\.deckProjectStatus, ProjectStatus(
            projectName: "DevDeck",
            branch: "main",
            changedFiles: 3,
            lastAction: LastActionResult(title: "Build", succeeded: true, finishedAt: .now.addingTimeInterval(-120))
        ))
        .padding()
    }
}
