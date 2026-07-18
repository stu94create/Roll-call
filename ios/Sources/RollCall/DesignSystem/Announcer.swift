import SwiftUI

/// Small wrapper around VoiceOver announcements so mark/save feedback is spoken
/// without stealing focus.
enum Announcer {
    static func say(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }
}
