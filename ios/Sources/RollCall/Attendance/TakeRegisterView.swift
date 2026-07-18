import SwiftUI
import SwiftData

/// Take a register for a group: mark each member, then save it as a dated
/// `Session`. This is the app's core screen and its accessibility showcase —
/// custom VoiceOver actions per row, custom rotors to jump to absent / unmarked
/// members, Magic Tap to save, and spoken feedback on every change.
struct TakeRegisterView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var group: Group

    /// Transient marks keyed by member id. Absence from the map = "not yet marked".
    @State private var marks: [UUID: AttendanceStatus] = [:]
    @State private var subjectTitle = ""
    @State private var sessionDate = Date.now
    @State private var showingSavedConfirmation = false

    @Namespace private var rotor

    private var members: [Member] { group.sortedMembers }
    private var unmarked: [Member] { members.filter { marks[$0.id] == nil } }
    private var absentMembers: [Member] { members.filter { marks[$0.id] == .absent } }
    private var presentCount: Int { members.filter { (marks[$0.id] ?? .absent).countsAsPresent }.count }

    var body: some View {
        NavigationStack {
            List {
                summarySection
                membersSection
            }
            .listStyle(.insetGrouped)
            // Rotors: spin the VoiceOver rotor to "Not yet marked" or "Absent"
            // and swipe to jump straight between those members.
            .accessibilityRotor("Not yet marked") {
                ForEach(unmarked) { member in
                    AccessibilityRotorEntry(Text(member.name), id: member.id, in: rotor)
                }
            }
            .accessibilityRotor("Absent") {
                ForEach(absentMembers) { member in
                    AccessibilityRotorEntry(Text(member.name), id: member.id, in: rotor)
                }
            }
            // Magic Tap (two-finger double tap) saves the register.
            .accessibilityAction(.magicTap) { save() }
            .navigationTitle("Take Register")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
                ToolbarItem(placement: .topBarLeading) { markAllMenu }
            }
            .onAppear(perform: primeDefaults)
        }
    }

    // MARK: Sections

    private var summarySection: some View {
        Section {
            DatePicker("Date", selection: $sessionDate, displayedComponents: [.date])

            if group.subjectTitles.isEmpty {
                TextField("Subject (optional)", text: $subjectTitle)
                    .textInputAutocapitalization(.words)
            } else {
                Picker("Subject", selection: $subjectTitle) {
                    Text("None").tag("")
                    ForEach(group.subjectTitles, id: \.self) { title in
                        Text(title).tag(title)
                    }
                }
            }

            LabeledContent("Present") {
                Text("\(presentCount) of \(members.count)")
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var membersSection: some View {
        Section {
            ForEach(members) { member in
                RegisterRow(
                    member: member,
                    status: marks[member.id],
                    onSet: { set($0, for: member) }
                )
                .accessibilityRotorEntry(id: member.id, in: rotor)
            }
        } header: {
            Text("\(members.count) members")
        } footer: {
            Text("Swipe up or down on a member with VoiceOver to mark them.")
        }
    }

    private var markAllMenu: some View {
        Menu {
            Button {
                setAll(.present)
            } label: {
                Label("Mark all present", systemImage: "checkmark.circle")
            }
            Button {
                setAll(.absent)
            } label: {
                Label("Mark all absent", systemImage: "xmark.circle")
            }
            Button(role: .destructive) {
                marks.removeAll()
                Announcer.say("Cleared all marks")
            } label: {
                Label("Clear all", systemImage: "arrow.counterclockwise")
            }
        } label: {
            Label("Mark all", systemImage: "checklist")
        }
    }

    // MARK: Actions

    /// Everyone starts absent so a saved register always has a mark per member;
    /// the user flips the ones who showed up.
    private func primeDefaults() {
        guard marks.isEmpty else { return }
        subjectTitle = group.subjectTitles.first ?? ""
        for member in members where marks[member.id] == nil {
            marks[member.id] = .absent
        }
    }

    private func set(_ status: AttendanceStatus, for member: Member) {
        marks[member.id] = status
        Announcer.say("\(member.name) marked \(status.label.lowercased())")
    }

    private func setAll(_ status: AttendanceStatus) {
        for member in members { marks[member.id] = status }
        Announcer.say("All marked \(status.label.lowercased())")
    }

    private func save() {
        let session = Session(date: sessionDate,
                              subjectTitle: subjectTitle.trimmingCharacters(in: .whitespaces),
                              group: group)
        context.insert(session)
        for member in members {
            let status = marks[member.id] ?? .absent
            context.insert(AttendanceMark(status: status, member: member, session: session))
        }
        Announcer.say("Register saved. \(presentCount) of \(members.count) present.")
        dismiss()
    }
}

/// One member row in the register, with a compact four-way status control and a
/// self-contained VoiceOver representation (label + value + custom actions).
struct RegisterRow: View {
    let member: Member
    let status: AttendanceStatus?
    let onSet: (AttendanceStatus) -> Void

    var body: some View {
        HStack {
            Text(member.name)
                .font(.body)
            Spacer()
            HStack(spacing: 6) {
                ForEach(AttendanceStatus.allCases) { option in
                    Button {
                        onSet(option)
                    } label: {
                        Image(systemName: option.symbolName)
                            .font(.title3)
                            .foregroundStyle(status == option ? .white : option.tint)
                            .frame(width: 34, height: 34)
                            .background(status == option ? option.tint : option.tint.opacity(0.15),
                                        in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 2)
        // Collapse the row into a single VoiceOver element with actions instead
        // of five separate buttons, so marking is fast and unambiguous.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(member.name)
        .accessibilityValue(status?.label ?? "Not marked")
        .accessibilityActions {
            ForEach(AttendanceStatus.allCases) { option in
                Button("Mark \(option.label.lowercased())") { onSet(option) }
            }
        }
    }
}

#Preview {
    TakeRegisterView(group: (try! PreviewData.container.mainContext
        .fetch(FetchDescriptor<Group>())).first!)
    .modelContainer(PreviewData.container)
}
