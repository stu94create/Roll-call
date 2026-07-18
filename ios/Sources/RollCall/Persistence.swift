import Foundation
import SwiftData

/// Builds the app's `ModelContainer`, optionally backed by the user's private
/// CloudKit database.
///
/// Sync is a user choice (Settings → iCloud sync). Because switching the
/// CloudKit backing requires a fresh container, the choice is read once at
/// launch; toggling it prompts the user to relaunch. When sync is off — or when
/// the build is unsigned (Simulator) and has no iCloud entitlement — the app
/// runs against a purely local store and everything still works.
enum Persistence {

    static let iCloudDefaultsKey = "iCloudSyncEnabled"

    static let schema = Schema([
        Group.self,
        Member.self,
        Session.self,
        AttendanceMark.self,
    ])

    static func makeContainer() -> ModelContainer {
        let cloudEnabled = UserDefaults.standard.bool(forKey: iCloudDefaultsKey)
        return makeContainer(cloudEnabled: cloudEnabled)
    }

    static func makeContainer(cloudEnabled: Bool) -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: cloudEnabled ? .automatic : .none
        )

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // If a CloudKit-backed container fails to open (e.g. no entitlement
            // on an unsigned build, or the user isn't signed into iCloud), fall
            // back to a local store so the app is never dead on launch.
            let localFallback = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )
            do {
                return try ModelContainer(for: schema, configurations: [localFallback])
            } catch {
                // Last resort: an in-memory store keeps the UI alive this session.
                let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                // A container for the fixed app schema should not fail to build;
                // if it somehow does there is nothing sensible left to do.
                return try! ModelContainer(for: schema, configurations: [memory])
            }
        }
    }
}
