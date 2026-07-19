import SwiftUI
import SwiftData

@main
struct RollCallApp: App {
    /// One container for the whole app, wired for local or iCloud storage
    /// depending on the user's saved preference.
    let container = Persistence.makeContainer()

    @AppStorage("appTextSize") private var textSizeRaw = TextSizePreference.system.rawValue

    var body: some Scene {
        WindowGroup {
            let pref = TextSizePreference(rawValue: textSizeRaw) ?? .system
            if let size = pref.override {
                RootView().dynamicTypeSize(size)
            } else {
                RootView()
            }
        }
        .modelContainer(container)
    }
}

/// Optional app-level text-size boost layered on top of the system Dynamic Type
/// setting (extends the PWA's text-size control).
enum TextSizePreference: String, CaseIterable, Identifiable {
    case system
    case large
    case extraLarge

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system:     return "System"
        case .large:      return "Large"
        case .extraLarge: return "Extra Large"
        }
    }

    /// A floor applied to the environment; `nil` means "follow the system".
    var override: DynamicTypeSize? {
        switch self {
        case .system:     return nil
        case .large:      return .xLarge
        case .extraLarge: return .accessibility2
        }
    }
}
