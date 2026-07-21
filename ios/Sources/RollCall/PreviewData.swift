import SwiftUI
import SwiftData

/// Shared in-memory container with sample data, used by SwiftUI previews only.
enum PreviewData {
    @MainActor
    static let container: ModelContainer = {
        let config = ModelConfiguration(schema: Persistence.schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: Persistence.schema, configurations: [config])
        let context = container.mainContext

        let group = Group(name: "Tuesday Coaching", organisation: "Community Hub",
                          icon: "figure.run", colour: .green,
                          subjectTitles: ["Weekly Session", "Catch-up"])
        context.insert(group)

        let names = ["Alex Rivera", "Sam Okafor", "Priya Nair", "Jordan Lee", "Mia Costa"]
        let members = names.map { Member(name: $0, group: group) }
        members.forEach { context.insert($0) }

        // Three past sessions with varied marks so previews show real history.
        for offset in 1...3 {
            let session = Session(date: Calendar.current.date(byAdding: .day, value: -7 * offset, to: .now)!,
                                  subjectTitle: "Weekly Session", group: group)
            context.insert(session)
            for (i, member) in members.enumerated() {
                let status: AttendanceStatus = (i + offset) % 4 == 0 ? .absent : .present
                context.insert(AttendanceMark(status: status, member: member, session: session))
            }
        }
        return container
    }()
}
