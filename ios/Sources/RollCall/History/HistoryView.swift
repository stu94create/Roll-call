import SwiftUI
import SwiftData

/// Global history tab: every saved register across all groups, newest first.
struct HistoryView: View {
    @Query(sort: \Session.date, order: .reverse) private var sessions: [Session]

    var body: some View {
        NavigationStack {
            SwiftUI.Group {
                if sessions.isEmpty {
                    ContentUnavailableView("No History Yet",
                                           systemImage: "clock.arrow.circlepath",
                                           description: Text("Saved registers appear here."))
                } else {
                    List {
                        ForEach(sessions) { session in
                            NavigationLink {
                                SessionDetailView(session: session)
                            } label: {
                                SessionRow(session: session, showGroup: true)
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
        }
    }
}

/// Per-group history: sessions plus a per-member attendance breakdown.
struct GroupHistoryView: View {
    @Bindable var group: Group

    var body: some View {
        List {
            if let rate = AttendanceStats.groupRate(group) {
                Section {
                    LabeledContent("Average attendance",
                                   value: AttendanceStats.percentString(rate))
                }
            }

            Section("Members") {
                if group.sortedMembers.isEmpty {
                    Text("No members yet.").foregroundStyle(.secondary)
                }
                ForEach(group.sortedMembers) { member in
                    NavigationLink {
                        MemberHistoryView(member: member, group: group)
                    } label: {
                        MemberHistoryRow(member: member, group: group)
                    }
                }
            }

            Section("Sessions") {
                if group.sortedSessions.isEmpty {
                    Text("No registers saved yet.").foregroundStyle(.secondary)
                }
                ForEach(group.sortedSessions) { session in
                    NavigationLink {
                        SessionDetailView(session: session)
                    } label: {
                        SessionRow(session: session, showGroup: false)
                    }
                }
            }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SessionRow: View {
    let session: Session
    let showGroup: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(session.date, format: .dateTime.weekday().day().month().year())
                    .font(.headline)
                Spacer()
                Text("\(session.presentCount)/\(session.total)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            if showGroup, let name = session.group?.name, !name.isEmpty {
                Text(name).font(.subheadline).foregroundStyle(.secondary)
            }
            if !session.subjectTitle.isEmpty {
                Text(session.subjectTitle).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let date = session.date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        var parts = [date]
        if showGroup, let name = session.group?.name, !name.isEmpty { parts.append(name) }
        if !session.subjectTitle.isEmpty { parts.append(session.subjectTitle) }
        parts.append("\(session.presentCount) of \(session.total) present")
        return parts.joined(separator: ", ")
    }
}

struct MemberHistoryRow: View {
    let member: Member
    let group: Group

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(member.name)
                if AttendanceStats.missedLast(3, member: member, in: group) {
                    Text("Missed last 3")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            Spacer()
            Text(AttendanceStats.percentString(AttendanceStats.rate(for: member, in: group)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var label: String {
        var parts = [member.name,
                     "attendance \(AttendanceStats.percentString(AttendanceStats.rate(for: member, in: group)))"]
        if AttendanceStats.missedLast(3, member: member, in: group) {
            parts.append("missed the last 3 sessions")
        }
        return parts.joined(separator: ", ")
    }
}

#Preview("Global") {
    HistoryView().modelContainer(PreviewData.container)
}

#Preview("Group") {
    NavigationStack {
        GroupHistoryView(group: (try! PreviewData.container.mainContext
            .fetch(FetchDescriptor<Group>())).first!)
    }
    .modelContainer(PreviewData.container)
}
