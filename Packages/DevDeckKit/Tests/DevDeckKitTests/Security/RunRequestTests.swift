import Foundation
import Testing
@testable import DevDeckKit

struct RunRequestTests {
    private func decode(_ json: String) throws -> RunRequest {
        try JSONDecoder().decode(RunRequest.self, from: Data(json.utf8))
    }

    @Test func decodesRunAction() throws {
        let data = try JSONEncoder().encode(RunActionRequest(actionID: "build"))
        let request = try JSONDecoder().decode(RunRequest.self, from: data)
        guard case .runAction(let run) = request else {
            Issue.record("Expected a run request")
            return
        }
        #expect(run.actionID == "build")
    }

    @Test func decodesSelectProject() throws {
        let data = try JSONEncoder().encode(SelectProjectRequest(projectID: "p1"))
        let request = try JSONDecoder().decode(RunRequest.self, from: data)
        guard case .selectProject(let select) = request else {
            Issue.record("Expected a select project request")
            return
        }
        #expect(select.projectID == "p1")
    }

    @Test func rejectsBothFields() {
        #expect(throws: (any Error).self) {
            try decode(#"{"actionID":"build","projectID":"p1"}"#)
        }
    }

    @Test func rejectsNeitherField() {
        #expect(throws: (any Error).self) {
            try decode(#"{"command":"rm -rf ~"}"#)
        }
    }

    @Test func syncWithoutProjectsStillDecodes() throws {
        let encoded = try JSONEncoder().encode(DeckSyncMessage(actions: []))
        let decoded = try JSONDecoder().decode(DeckSyncMessage.self, from: encoded)
        #expect(decoded.projects == nil)
        #expect(decoded.activeProjectID == nil)
    }

    @Test func syncCarriesProjectNamesOnly() throws {
        let sync = DeckSyncMessage(
            actions: [],
            projects: [DeckProject(id: "p1", name: "DevDeck")],
            activeProjectID: "p1"
        )
        let json = String(decoding: try JSONEncoder().encode(sync), as: UTF8.self)
        #expect(!json.contains("path"))
        let decoded = try JSONDecoder().decode(DeckSyncMessage.self, from: Data(json.utf8))
        #expect(decoded.projects == [DeckProject(id: "p1", name: "DevDeck")])
        #expect(decoded.activeProjectID == "p1")
    }
}
