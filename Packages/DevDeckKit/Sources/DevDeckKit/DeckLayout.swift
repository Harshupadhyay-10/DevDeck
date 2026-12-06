import Foundation

/// How the deck screen is arranged beyond its actions: the widgets shown
/// above the buttons and whether the phone runs as a kiosk. Designed on
/// the Mac and synced to the phone with the deck. Display-only: nothing
/// here can run anything on either device.
public struct DeckLayout: Codable, Hashable, Sendable {
    public var widgets: [DeckWidget]
    /// With widgets, the deck has two pages the phone swipes between:
    /// buttons and widgets. This puts the widgets page first.
    public var widgetsFirst: Bool
    public var kiosk: KioskSettings

    public init(widgets: [DeckWidget] = [], widgetsFirst: Bool = false, kiosk: KioskSettings = KioskSettings()) {
        self.widgets = widgets
        self.widgetsFirst = widgetsFirst
        self.kiosk = kiosk
    }

    // Every field falls back to its default, so a layout from an older
    // Mac that lacks a newer field still decodes.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        widgets = try c.decodeIfPresent([DeckWidget].self, forKey: .widgets) ?? []
        widgetsFirst = try c.decodeIfPresent(Bool.self, forKey: .widgetsFirst) ?? false
        kiosk = try c.decodeIfPresent(KioskSettings.self, forKey: .kiosk) ?? KioskSettings()
    }

    /// No widgets: what a phone shows before its first sync, and what an
    /// older Mac without layouts implies.
    public static let `default` = DeckLayout()

    /// What a new Mac starts with: a widgets page with the time, date,
    /// local weather and Home lights (or project status), ready for kiosk
    /// use. Kiosk mode itself stays off until turned on.
    public static let starter = DeckLayout(widgets: [
        DeckWidget(id: "starter-clock", kind: .clock, size: .large),
        DeckWidget(id: "starter-date", kind: .date),
        DeckWidget(id: "starter-weather", kind: .weather),
        DeckWidget(id: "starter-home", kind: .home, size: .large),
    ])
}

/// Turns the phone into a dedicated, always-on panel: no navigation bar,
/// optionally no status bar, and the screen kept awake.
public struct KioskSettings: Codable, Hashable, Sendable {
    public var isEnabled: Bool
    public var keepsScreenAwake: Bool
    public var hidesStatusBar: Bool

    public init(isEnabled: Bool = false, keepsScreenAwake: Bool = true, hidesStatusBar: Bool = true) {
        self.isEnabled = isEnabled
        self.keepsScreenAwake = keepsScreenAwake
        self.hidesStatusBar = hidesStatusBar
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
        keepsScreenAwake = try c.decodeIfPresent(Bool.self, forKey: .keepsScreenAwake) ?? true
        hidesStatusBar = try c.decodeIfPresent(Bool.self, forKey: .hidesStatusBar) ?? true
    }
}

/// One glanceable panel above the deck's buttons. Kept as a flat struct
/// with a few optional settings, rather than an enum with payloads, so
/// it is easy to edit in a form and so a kind this build does not know
/// decodes as `.unsupported` instead of failing the whole deck sync.
public struct DeckWidget: Identifiable, Codable, Hashable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable {
        case clock
        case date
        case countdown
        case stopwatch
        case note
        case battery
        /// Local weather, from Apple Weather on the phone.
        case weather
        /// The phone's Home lights, or the Mac's project status when there
        /// are none.
        case home
        case unsupported

        public init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Kind(rawValue: raw) ?? .unsupported
        }

        /// Kinds that can be added from the editor.
        public static var addable: [Kind] { allCases.filter { $0 != .unsupported } }

        public var displayName: String {
            switch self {
            case .clock: "Clock"
            case .date: "Date"
            case .countdown: "Countdown"
            case .stopwatch: "Stopwatch"
            case .note: "Note"
            case .battery: "Phone Battery"
            case .weather: "Weather"
            case .home: "Home Lights"
            case .unsupported: "Unsupported Widget"
            }
        }

        public var systemImage: String {
            switch self {
            case .clock: "clock"
            case .date: "calendar"
            case .countdown: "hourglass"
            case .stopwatch: "stopwatch"
            case .note: "text.alignleft"
            case .battery: "battery.75percent"
            case .weather: "cloud.sun"
            case .home: "lightbulb.2"
            case .unsupported: "questionmark.square.dashed"
            }
        }
    }

    public enum Size: String, Codable, CaseIterable, Sendable {
        /// Shares a row with other regular widgets.
        case regular
        /// Spans the full width of the deck.
        case large

        public init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Size(rawValue: raw) ?? .regular
        }
    }

    public let id: String
    public var kind: Kind
    public var size: Size
    /// The note's text, or the countdown's label.
    public var text: String
    /// The countdown's target.
    public var targetDate: Date?
    public var showsSeconds: Bool
    public var uses24HourTime: Bool

    public init(
        id: String = UUID().uuidString,
        kind: Kind,
        size: Size = .regular,
        text: String = "",
        targetDate: Date? = nil,
        showsSeconds: Bool = false,
        uses24HourTime: Bool = true
    ) {
        self.id = id
        self.kind = kind
        self.size = size
        self.text = text
        self.targetDate = targetDate
        self.showsSeconds = showsSeconds
        self.uses24HourTime = uses24HourTime
    }

    /// A new widget of the given kind with sensible starting settings.
    public static func new(_ kind: Kind, now: Date = .now) -> DeckWidget {
        switch kind {
        case .clock:
            DeckWidget(kind: .clock, size: .large)
        case .countdown:
            DeckWidget(kind: .countdown, text: "Countdown", targetDate: now.addingTimeInterval(60 * 60))
        case .note:
            DeckWidget(kind: .note, text: "Note")
        case .home:
            DeckWidget(kind: .home, size: .large)
        default:
            DeckWidget(kind: kind)
        }
    }
}
