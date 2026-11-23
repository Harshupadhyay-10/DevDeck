import Foundation
import Testing
@testable import DevDeckKit

struct DeckLayoutTests {
    @Test func layoutRoundTripsThroughJSON() throws {
        let target = Date(timeIntervalSince1970: 1_800_000_000)
        let layout = DeckLayout(
            widgets: [
                DeckWidget(id: "c", kind: .clock, size: .large, showsSeconds: true, uses24HourTime: false),
                DeckWidget(id: "d", kind: .countdown, text: "Launch", targetDate: target),
            ],
            kiosk: KioskSettings(isEnabled: true, keepsScreenAwake: false, hidesStatusBar: true)
        )
        let decoded = try JSONDecoder().decode(DeckLayout.self, from: JSONEncoder().encode(layout))
        #expect(decoded == layout)
    }

    @Test func unknownWidgetKindDecodesAsUnsupported() throws {
        let json = #"{"id":"x","kind":"weather","size":"huge","text":"","showsSeconds":false,"uses24HourTime":true}"#
        let widget = try JSONDecoder().decode(DeckWidget.self, from: Data(json.utf8))
        #expect(widget.kind == .unsupported)
        #expect(widget.size == .regular)
    }

    @Test func syncFromOlderMacWithoutLayoutStillDecodes() throws {
        let json = #"{"actions":[],"background":{"none":{}}}"#
        let sync = try JSONDecoder().decode(DeckSyncMessage.self, from: Data(json.utf8))
        #expect(sync.layout == nil)
    }

    @Test func newWidgetsStartWithUsefulSettings() {
        let now = Date(timeIntervalSince1970: 0)
        #expect(DeckWidget.new(.clock).size == .large)
        #expect(DeckWidget.new(.countdown, now: now).targetDate == now.addingTimeInterval(3600))
        #expect(DeckWidget.new(.note).text == "Note")
        #expect(!DeckWidget.Kind.addable.contains(.unsupported))
    }
}
