import SwiftUI

/// How a member was marked for a given session.
///
/// Stored on `AttendanceMark` as its raw `String` (CloudKit-friendly), but used
/// as this enum everywhere in the UI.
enum AttendanceStatus: String, CaseIterable, Identifiable, Codable {
    case present
    case absent
    case late
    case excused

    var id: String { rawValue }

    /// Human label shown in the UI and spoken by VoiceOver.
    var label: String {
        switch self {
        case .present: return "Present"
        case .absent:  return "Absent"
        case .late:    return "Late"
        case .excused: return "Excused"
        }
    }

    /// SF Symbol used on the status control.
    var symbolName: String {
        switch self {
        case .present: return "checkmark.circle.fill"
        case .absent:  return "xmark.circle.fill"
        case .late:    return "clock.fill"
        case .excused: return "hand.raised.fill"
        }
    }

    var tint: Color {
        switch self {
        case .present: return .green
        case .absent:  return .red
        case .late:    return .orange
        case .excused: return .blue
        }
    }

    /// Counts as attended for attendance-rate purposes. Late still counts as
    /// having shown up; excused is a sanctioned absence and is excluded from the
    /// rate denominator (see `AttendanceStats`).
    var countsAsPresent: Bool {
        self == .present || self == .late
    }
}
