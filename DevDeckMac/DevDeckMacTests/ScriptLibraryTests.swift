//
//  ScriptLibraryTests.swift
//  DevDeckMacTests
//

import Foundation
import Testing
@testable import DevDeckMac

struct ScriptLibraryTests {
    private let repo = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    @Test func loadsOneHundredUniqueScripts() {
        let scripts = ScriptLibrary.all
        #expect(scripts.count == 100)
        #expect(Set(scripts.map(\.id)).count == scripts.count)
        #expect(Set(scripts.map(\.id)).isDisjoint(with: DefaultScripts.scripts.keys))
        #expect(scripts.allSatisfy { ["home", "project"].contains($0.folder) && !$0.script.isEmpty })
    }

    @Test func websiteCopyMatchesApp() throws {
        let app = try Data(contentsOf: repo.appending(path: "DevDeckMac/DevDeckMac/ScriptLibrary.json"))
        let site = try Data(contentsOf: repo.appending(path: "website/assets/scripts.json"))
        #expect(app == site, "Copy DevDeckMac/DevDeckMac/ScriptLibrary.json to website/assets/scripts.json")
    }

    @Test func categoriesKeepFileOrder() {
        #expect(ScriptLibrary.categories(of: ScriptLibrary.all).first == "Media and Sound")
    }
}
