import SwiftUI
import SwiftData

/// Manage the people in a group: add one at a time or paste a whole list,
/// search, rename, and remove.
struct MembersView: View {
    @Environment(\.modelContext) private var context
    @Bindable var group: Group

    @State private var search = ""
    @State private var newName = ""
    @State private var showingPaste = false
    @State private var renaming: Member?

    private var filtered: [Member] {
        let all = group.sortedMembers
        guard !search.trimmingCharacters(in: .whitespaces).isEmpty else { return all }
        return all.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("Add a member", text: $newName)
                        .textInputAutocapitalization(.words)
                        .onSubmit(addOne)
                    Button("Add", action: addOne)
                        .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                Button {
                    showingPaste = true
                } label: {
                    Label("Paste a list", systemImage: "doc.on.clipboard")
                }
            }

            Section {
                if filtered.isEmpty {
                    Text(group.sortedMembers.isEmpty ? "No members yet." : "No matches.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filtered) { member in
                        MemberRow(member: member, group: group)
                            .accessibilityActions {
                                Button("Rename") { renaming = member }
                                Button("Delete", role: .destructive) { delete(member) }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) { delete(member) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button { renaming = member } label: {
                                    Label("Rename", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                    }
                }
            } header: {
                Text("\(group.sortedMembers.count) members")
            }
        }
        .navigationTitle("Members")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Search members")
        .sheet(isPresented: $showingPaste) {
            PasteMembersView(group: group)
        }
        .sheet(item: $renaming) { member in
            RenameMemberView(member: member)
        }
    }

    private func addOne() {
        let trimmed = newName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        context.insert(Member(name: trimmed, group: group))
        newName = ""
    }

    private func delete(_ member: Member) {
        context.delete(member)
    }
}

struct MemberRow: View {
    let member: Member
    let group: Group

    var body: some View {
        HStack {
            Text(member.name)
            Spacer()
            if let rate = AttendanceStats.rate(for: member, in: group) {
                Text(AttendanceStats.percentString(rate))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var label: String {
        if let rate = AttendanceStats.rate(for: member, in: group) {
            return "\(member.name), attendance \(AttendanceStats.percentString(rate))"
        }
        return member.name
    }
}

/// Paste-a-list importer: one name per line (or comma-separated).
struct PasteMembersView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var group: Group

    @State private var text = ""

    private var parsedNames: [String] {
        text
            .split(whereSeparator: { $0 == "\n" || $0 == "," })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $text)
                        .frame(minHeight: 220)
                        .accessibilityLabel("Names, one per line")
                } header: {
                    Text("Paste names")
                } footer: {
                    Text("One name per line (commas also work). \(parsedNames.count) names detected.")
                }
            }
            .navigationTitle("Paste a List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add \(parsedNames.count)") { importNames() }
                        .disabled(parsedNames.isEmpty)
                }
            }
        }
    }

    private func importNames() {
        let existing = Set(group.sortedMembers.map { $0.name.lowercased() })
        for name in parsedNames where !existing.contains(name.lowercased()) {
            context.insert(Member(name: name, group: group))
        }
        dismiss()
    }
}

struct RenameMemberView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var member: Member
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                    .textInputAutocapitalization(.words)
            }
            .navigationTitle("Rename")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        member.name = name.trimmingCharacters(in: .whitespaces)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { name = member.name }
        }
    }
}

#Preview {
    NavigationStack {
        MembersView(group: (try! PreviewData.container.mainContext
            .fetch(FetchDescriptor<Group>())).first!)
    }
    .modelContainer(PreviewData.container)
}
