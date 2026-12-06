//
//  ProjectStore.swift
//  DevDeckMac
//

import DevDeckKit
import Foundation
import Observation

/// A folder the user chose on this Mac for actions to run in.
struct ProjectFolder: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var path: String

    var url: URL { URL(fileURLWithPath: path, isDirectory: true) }
}

/// Where one action's command runs.
enum ActionFolder: Codable, Hashable {
    /// Whichever project is active, which the phone can switch.
    case activeProject
    /// Always this project, whatever is active.
    case project(String)
    /// The user's home folder, for actions that need no project.
    case home
}

/// The project folders actions run in, which one is active, and which
/// folder each action uses. Paths stay on the Mac; the phone only ever
/// sees ids and names, and can only switch to a folder listed here.
@Observable
final class ProjectStore {
    private struct Stored: Codable {
        var projects: [ProjectFolder] = []
        var activeProjectID: String?
        var actionFolders: [String: ActionFolder] = [:]
    }

    private(set) var projects: [ProjectFolder] = []
    private(set) var activeProjectID: String?
    private var actionFolders: [String: ActionFolder] = [:]

    private let fileURL = MacStorage.fileURL(named: "projects.json")

    init() {
        load()
    }

    var activeProject: ProjectFolder? {
        projects.first { $0.id == activeProjectID }
    }

    /// What the phone is told: ids and names, never paths.
    var summaries: [DeckProject] {
        projects.map { DeckProject(id: $0.id, name: $0.name) }
    }

    @discardableResult
    func add(_ url: URL) -> ProjectFolder {
        let path = url.standardizedFileURL.path
        if let existing = projects.first(where: { $0.path == path }) {
            return existing
        }
        let project = ProjectFolder(id: UUID().uuidString, name: url.lastPathComponent, path: path)
        projects.append(project)
        if activeProjectID == nil {
            activeProjectID = project.id
        }
        save()
        return project
    }

    func remove(_ project: ProjectFolder) {
        projects.removeAll { $0.id == project.id }
        if activeProjectID == project.id {
            activeProjectID = projects.first?.id
        }
        for (actionID, folder) in actionFolders where folder == .project(project.id) {
            actionFolders[actionID] = .activeProject
        }
        save()
    }

    /// Only switches to a folder already in the list.
    @discardableResult
    func setActive(_ projectID: String) -> Bool {
        guard projects.contains(where: { $0.id == projectID }) else { return false }
        activeProjectID = projectID
        save()
        return true
    }

    func folder(for actionID: String) -> ActionFolder {
        if let folder = actionFolders[actionID] {
            return folder
        }
        return DefaultScripts.homeFolderActionIDs.contains(actionID) ? .home : .activeProject
    }

    func setFolder(_ folder: ActionFolder, for actionID: String) {
        actionFolders[actionID] = folder
        save()
    }

    func removeFolder(for actionID: String) {
        actionFolders.removeValue(forKey: actionID)
        save()
    }

    enum FolderError: Error {
        case noProject
        case missing(String)

        var message: String {
            switch self {
            case .noProject: "Choose a project folder on your Mac first."
            case .missing(let name): "The folder \(name) is missing on your Mac."
            }
        }
    }

    /// The folder this action's command runs in, checked to exist now.
    func workingDirectory(for actionID: String) -> Result<URL, FolderError> {
        let project: ProjectFolder?
        switch folder(for: actionID) {
        case .home:
            return .success(FileManager.default.homeDirectoryForCurrentUser)
        case .activeProject:
            if activeProject == nil, DefaultScripts.projectOrHomeActionIDs.contains(actionID) {
                return .success(FileManager.default.homeDirectoryForCurrentUser)
            }
            project = activeProject
        case .project(let id):
            project = projects.first { $0.id == id }
        }
        guard let project else { return .failure(.noProject) }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: project.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            return .failure(.missing(project.name))
        }
        return .success(project.url)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        projects = stored.projects
        activeProjectID = stored.activeProjectID
        actionFolders = stored.actionFolders
    }

    private func save() {
        let stored = Stored(projects: projects, activeProjectID: activeProjectID, actionFolders: actionFolders)
        guard let data = try? JSONEncoder().encode(stored) else { return }
        MacStorage.write(data, to: fileURL)
    }
}
