import SwiftUI

/// The colour palette a group can be tagged with — mirrors the five themes from
/// the original Roll-Call web app (amber/green/blue/white/red), expressed as
/// system colours so they adapt to light/dark mode automatically.
enum ThemeColour: String, CaseIterable, Identifiable {
    case amber
    case green
    case blue
    case neutral   // was "white" in the PWA; neutral reads better in dark mode
    case red

    var id: String { rawValue }

    var label: String {
        switch self {
        case .amber:   return "Amber"
        case .green:   return "Green"
        case .blue:    return "Blue"
        case .neutral: return "Neutral"
        case .red:     return "Red"
        }
    }

    var color: Color {
        switch self {
        case .amber:   return .orange
        case .green:   return .green
        case .blue:    return .blue
        case .neutral: return .secondary
        case .red:     return .red
        }
    }
}

extension Color {
    /// A soft fill derived from a theme colour, for card backgrounds.
    /// Returns a `Color` (not `some View`) so it can be used as a `ShapeStyle`
    /// in `.background(_:in:)`.
    func softFill(_ opacity: Double = 0.14) -> Color {
        self.opacity(opacity)
    }
}
