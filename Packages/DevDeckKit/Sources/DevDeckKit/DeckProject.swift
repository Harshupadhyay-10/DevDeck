import Foundation

/// A project folder as the phone sees it: an id to ask for and a name to
/// show. The folder's path stays on the Mac and is never part of this.
public struct DeckProject: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}
