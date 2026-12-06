//
//  PermissionPrompt.swift
//  DevDeckIOS
//

import Observation

/// Which widget permission is being explained, shared with the widget
/// tiles that ask for it.
@Observable
final class PermissionPrompt {
    var shown: WidgetPermission?
}
