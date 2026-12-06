import Foundation

/// A glance at the Mac's active project, shown on the phone's Home tile
/// when there are no lights to control. Names and counts only: no paths,
/// file names, diffs or command output ever leave the Mac.
public struct ProjectStatus: Codable, Hashable, Sendable {
    public var projectName: String
    /// The checked-out branch, or nil when the folder is not a Git
    /// repository.
    public var branch: String?
    /// How many files have uncommitted changes.
    public var changedFiles: Int
    public var lastAction: LastActionResult?

    public init(projectName: String, branch: String? = nil, changedFiles: Int = 0, lastAction: LastActionResult? = nil) {
        self.projectName = projectName
        self.branch = branch
        self.changedFiles = changedFiles
        self.lastAction = lastAction
    }
}

/// The outcome of the most recent button run on the Mac.
public struct LastActionResult: Codable, Hashable, Sendable {
    public var title: String
    public var succeeded: Bool
    public var finishedAt: Date

    public init(title: String, succeeded: Bool, finishedAt: Date) {
        self.title = title
        self.succeeded = succeeded
        self.finishedAt = finishedAt
    }
}
