import Foundation

/// A phone's screen size in points, so the Mac's live preview can show
/// the deck at the paired phone's actual proportions instead of a
/// generic guess.
public struct DeviceScreenInfo: Codable, Hashable, Sendable {
    public let widthPoints: Double
    public let heightPoints: Double

    public init(widthPoints: Double, heightPoints: Double) {
        self.widthPoints = widthPoints
        self.heightPoints = heightPoints
    }
}

/// The first message on an authenticated run connection: identity plus a
/// fresh nonce. Unlike pairing, there is no out-of-band secret here —
/// trust comes from each side's long-term key already being pinned from
/// pairing, and the nonces make every session's derived key unique.
public struct RunHello: Codable, Sendable {
    public let publicKey: Data
    public let nonce: Data
    public let deviceScreen: DeviceScreenInfo?

    public init(publicKey: Data, nonce: Data, deviceScreen: DeviceScreenInfo? = nil) {
        self.publicKey = publicKey
        self.nonce = nonce
        self.deviceScreen = deviceScreen
    }
}

/// A generic encrypted envelope for everything exchanged after the
/// session key is confirmed. The inner JSON is never sent in the clear.
public struct SecureEnvelope: Codable, Sendable {
    public let sealed: Data

    public init(sealed: Data) {
        self.sealed = sealed
    }
}

/// Whether the Mac allows the permissions its default buttons need, so
/// the phone can say what will not work. On/off flags only; nothing else
/// about the Mac is sent.
public struct MacPermissionStatus: Codable, Hashable, Sendable {
    /// Screen Recording, for the Screenshot button.
    public let screenRecording: Bool
    /// Accessibility, so the volume buttons show the macOS volume overlay.
    public let accessibility: Bool

    public init(screenRecording: Bool, accessibility: Bool) {
        self.screenRecording = screenRecording
        self.accessibility = accessibility
    }
}

/// The Mac's current action list, sent after every successful
/// authentication so the phone never shows a stale or sample deck.
///
/// `layout` is display-only (widgets and kiosk flags) and optional, so a
/// Mac that predates it still syncs and the phone falls back to the
/// default layout. Older phones ignore the field when decoding.
public struct DeckSyncMessage: Codable, Sendable {
    public let actions: [DeckAction]
    public let background: TileStyle.Background
    public let layout: DeckLayout?
    /// The project folders set up on the Mac, by id and display name
    /// only. Folder paths never leave the Mac. Optional so an older Mac
    /// still syncs.
    public let projects: [DeckProject]?
    public let activeProjectID: String?
    /// The active project's branch, change count and last result, for the
    /// Home tile. Names and counts only. Optional so an older Mac still
    /// syncs.
    public let projectStatus: ProjectStatus?
    /// The Mac's permissions for its default buttons. Optional so an older
    /// Mac still syncs.
    public let macPermissions: MacPermissionStatus?

    public init(
        actions: [DeckAction],
        background: TileStyle.Background = .none,
        layout: DeckLayout? = nil,
        projects: [DeckProject]? = nil,
        activeProjectID: String? = nil,
        projectStatus: ProjectStatus? = nil,
        macPermissions: MacPermissionStatus? = nil
    ) {
        self.actions = actions
        self.background = background
        self.layout = layout
        self.projects = projects
        self.activeProjectID = activeProjectID
        self.projectStatus = projectStatus
        self.macPermissions = macPermissions
    }
}

/// Asks the Mac to run one action, identified only by id, never a
/// command string.
public struct RunActionRequest: Codable, Sendable {
    public let actionID: String

    public init(actionID: String) {
        self.actionID = actionID
    }
}

/// Asks the Mac to make one of its own project folders the active one,
/// identified only by id. The phone can pick among folders the Mac
/// already has; it can never name a path.
public struct SelectProjectRequest: Codable, Sendable {
    public let projectID: String

    public init(projectID: String) {
        self.projectID = projectID
    }
}

public struct SelectProjectResult: Codable, Sendable {
    public let projectID: String
    public let succeeded: Bool
    public let errorMessage: String?

    public init(projectID: String, succeeded: Bool, errorMessage: String? = nil) {
        self.projectID = projectID
        self.succeeded = succeeded
        self.errorMessage = errorMessage
    }
}

/// Every request a phone may send after the deck sync. Decoding fails,
/// and the Mac drops the connection, for anything that is not exactly
/// one of these.
public enum RunRequest: Decodable, Sendable {
    case runAction(RunActionRequest)
    case selectProject(SelectProjectRequest)

    private enum CodingKeys: String, CodingKey {
        case actionID
        case projectID
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let actionID = try container.decodeIfPresent(String.self, forKey: .actionID)
        let projectID = try container.decodeIfPresent(String.self, forKey: .projectID)
        switch (actionID, projectID) {
        case (let actionID?, nil):
            self = .runAction(RunActionRequest(actionID: actionID))
        case (nil, let projectID?):
            self = .selectProject(SelectProjectRequest(projectID: projectID))
        default:
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: [], debugDescription: "Not exactly one known request.")
            )
        }
    }
}

public struct RunActionResult: Codable, Sendable {
    public let actionID: String
    public let succeeded: Bool
    public let errorMessage: String?

    public init(actionID: String, succeeded: Bool, errorMessage: String? = nil) {
        self.actionID = actionID
        self.succeeded = succeeded
        self.errorMessage = errorMessage
    }
}
