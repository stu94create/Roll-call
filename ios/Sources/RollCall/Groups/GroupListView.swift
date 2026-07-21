import SwiftUI
import SwiftData

/// Home screen: every group you take attendance for.
struct GroupListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Group.name) private var groups: [Group]

    @State private var editing: Group?
    @State private var newChoice: NewGroupChoice?

    /// What the "+" menu can start: a blank group or a preset-seeded one.
    private enum NewGroupChoice: Identifiable {
        case blank
        case preset(GroupPreset)
        var id: String {
            switch self {
            case .blank: return "blank"
            case .preset(let p): return p.id.uuidString
            }
        }
        var preset: GroupPreset? {
            if case .preset(let p) = self { return p }
            return nil
        }
    }

    var body: some View {
        NavigationStack {
            SwiftUI.Group {
                if groups.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Groups")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            newChoice = .blank
                        } label: {
                            Label("Blank group", systemImage: "plus")
                        }
                        Section("Start from a template") {
                            ForEach(GroupPreset.all) { preset in
                                Button {
                                    newChoice = .preset(preset)
                                } label: {
                                    Label(preset.label, systemImage: preset.icon)
                                }
                            }
                        }
                    } label: {
                        Label("Add Group", systemImage: "plus")
                    }
                    .accessibilityLabel("Add group")
                }
            }
            .sheet(item: $newChoice) { choice in
                GroupEditView(group: nil, preset: choice.preset)
            }
            .sheet(item: $editing) { group in
                GroupEditView(group: group)
            }
        }
    }

    private var list: some View {
        List {
            ForEach(groups) { group in
                NavigationLink {
                    GroupDetailView(group: group)
                } label: {
                    GroupRow(group: group)
                }
                // VoiceOver swipe-menu actions, mirrored as visual swipe actions.
                .accessibilityActions {
                    Button("Edit") { editing = group }
                    Button("Delete", role: .destructive) { delete(group) }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) { delete(group) } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    Button { editing = group } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    .tint(.blue)
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Groups Yet", systemImage: "person.3")
        } description: {
            Text("Create a class, team, or club to start taking attendance.")
        } actions: {
            Button("Add Group") { newChoice = .blank }
                .buttonStyle(.borderedProminent)
        }
    }

    private func delete(_ group: Group) {
        context.delete(group)
    }
}

/// One row in the group list.
struct GroupRow: View {
    let group: Group

    private var memberCount: Int { group.members?.count ?? 0 }
    private var sessionCount: Int { group.sessions?.count ?? 0 }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: group.icon)
                .font(.title3)
                .foregroundStyle(group.colour.color)
                .frame(width: 34, height: 34)
                .background(group.colour.color.softFill(), in: RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(group.name.isEmpty ? "Untitled Group" : group.name)
                    .font(.headline)
                if !group.organisation.isEmpty {
                    Text(group.organisation)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let rate = AttendanceStats.groupRate(group) {
                Text(AttendanceStats.percentString(rate))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 4)
        // One clear utterance per row for VoiceOver.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        var parts = [group.name.isEmpty ? "Untitled group" : group.name]
        if !group.organisation.isEmpty { parts.append(group.organisation) }
        parts.append("\(memberCount) \(memberCount == 1 ? "member" : "members")")
        if sessionCount > 0 { parts.append("\(sessionCount) sessions recorded") }
        if let rate = AttendanceStats.groupRate(group) {
            parts.append("average attendance \(AttendanceStats.percentString(rate))")
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    GroupListView()
        .modelContainer(PreviewData.container)
}
