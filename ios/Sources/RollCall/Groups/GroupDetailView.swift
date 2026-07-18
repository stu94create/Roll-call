import SwiftUI
import SwiftData

/// The hub for a single group: take a register, manage members, review history.
struct GroupDetailView: View {
    @Bindable var group: Group

    @State private var takingRegister = false

    private var memberCount: Int { group.members?.count ?? 0 }

    var body: some View {
        List {
            Section {
                Button {
                    takingRegister = true
                } label: {
                    Label("Take Register", systemImage: "checklist")
                        .font(.headline)
                }
                .disabled(memberCount == 0)
                .accessibilityHint(memberCount == 0 ? "Add members first" : "Mark who is present")
            }

            Section("Overview") {
                LabeledContent("Members", value: "\(memberCount)")
                LabeledContent("Sessions", value: "\(group.sessions?.count ?? 0)")
                if let rate = AttendanceStats.groupRate(group) {
                    LabeledContent("Average attendance",
                                   value: AttendanceStats.percentString(rate))
                }
                let missing = AttendanceStats.membersMissingLast(3, in: group)
                if !missing.isEmpty {
                    NavigationLink {
                        GroupHistoryView(group: group)
                    } label: {
                        Label("\(missing.count) missed last 3 sessions",
                              systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    }
                }
            }

            Section {
                NavigationLink {
                    MembersView(group: group)
                } label: {
                    Label("Members", systemImage: "person.2.fill")
                }
                NavigationLink {
                    GroupHistoryView(group: group)
                } label: {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }
            }
        }
        .navigationTitle(group.name.isEmpty ? "Group" : group.name)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $takingRegister) {
            TakeRegisterView(group: group)
        }
    }
}

#Preview {
    NavigationStack {
        GroupDetailView(group: PreviewData.container.mainContext
            .insertedSampleGroup())
    }
    .modelContainer(PreviewData.container)
}

private extension ModelContext {
    /// Convenience for previews: fetch the first group in the sample container.
    func insertedSampleGroup() -> Group {
        (try? fetch(FetchDescriptor<Group>()))?.first ?? Group(name: "Sample")
    }
}
