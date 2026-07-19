import UIKit

/// Small wrapper around VoiceOver announcements so mark/save feedback is spoken
/// without stealing focus. Uses the long-stable UIKit API to avoid any
/// availability ambiguity.
enum Announcer {
    static func say(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
