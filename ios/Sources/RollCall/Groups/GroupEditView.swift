import SwiftUI
import SwiftData

/// Create a new group or edit an existing one.
struct GroupEditView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    /// nil = creating a new group.
    let group: Group?
    /// Optional quick-start template applied when creating a new group.
    var preset: GroupPreset? = nil

    @State private var name = ""
    @State private var organisation = ""
    @State private var icon = "person.3.fill"
    @State private var colour: ThemeColour = .blue
    @State private var emailRecipients = ""
    @State private var subjectTitles: [String] = []
    @State private var newTitle = ""

    private var isNew: Bool { group == nil }

    private let iconChoices = [
        "person.3.fill", "figure.run", "graduationcap.fill", "book.fill",
        "sportscourt.fill", "music.note", "paintbrush.fill", "leaf.fill",
        "heart.fill", "star.fill", "building.2.fill", "briefcase.fill",
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                    TextField("Organisation (optional)", text: $organisation)
                        .textInputAutocapitalization(.words)
                }

                Section("Icon") {
                    iconGrid
                }

                Section("Colour") {
                    Picker("Colour", selection: $colour) {
                        ForEach(ThemeColour.allCases) { theme in
                            Label(theme.label, systemImage: "circle.fill")
                                .foregroundStyle(theme.color)
                                .tag(theme)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }

                Section {
                    TextField("name@example.com, …", text: $emailRecipients,
                              axis: .vertical)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Email recipients")
                } footer: {
                    Text("Where the register is sent. Separate multiple addresses with commas.")
                }

                subjectTitlesSection
            }
            .navigationTitle(isNew ? "New Group" : "Edit Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: load)
        }
    }

    private var iconGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 48))], spacing: 12) {
            ForEach(iconChoices, id: \.self) { choice in
                Button {
                    icon = choice
                } label: {
                    Image(systemName: choice)
                        .font(.title2)
                        .frame(width: 44, height: 44)
                        .foregroundStyle(icon == choice ? .white : colour.color)
                        .background(icon == choice ? colour.color : colour.color.softFill(),
                                    in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(iconLabel(choice)))
                .accessibilityAddTraits(icon == choice ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(.vertical, 4)
    }

    private var subjectTitlesSection: some View {
        Section {
            ForEach(subjectTitles, id: \.self) { title in
                Text(title)
                    .accessibilityActions {
                        Button("Delete", role: .destructive) {
                            subjectTitles.removeAll { $0 == title }
                        }
                    }
            }
            .onDelete { subjectTitles.remove(atOffsets: $0) }

            HStack {
                TextField("Add a subject title", text: $newTitle)
                    .textInputAutocapitalization(.words)
                    .onSubmit(addTitle)
                Button("Add", action: addTitle)
                    .disabled(newTitle.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        } header: {
            Text("Subject titles")
        } footer: {
            Text("Reusable subjects you can pick when sending a register, e.g. “Weekly Session”.")
        }
    }

    private func iconLabel(_ symbol: String) -> String {
        symbol.replacingOccurrences(of: ".fill", with: "")
            .replacingOccurrences(of: ".", with: " ")
    }

    private func addTitle() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !subjectTitles.contains(trimmed) else { return }
        subjectTitles.append(trimmed)
        newTitle = ""
    }

    private func load() {
        guard let group else {
            // Creating new: seed from a preset if one was chosen.
            if let preset {
                icon = preset.icon
                colour = preset.colour
                subjectTitles = preset.subjectTitles
            }
            return
        }
        name = group.name
        organisation = group.organisation
        icon = group.icon
        colour = group.colour
        emailRecipients = group.emailRecipients
        subjectTitles = group.subjectTitles
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        if let group {
            group.name = trimmedName
            group.organisation = organisation
            group.icon = icon
            group.colour = colour
            group.emailRecipients = emailRecipients
            group.subjectTitles = subjectTitles
        } else {
            let newGroup = Group(name: trimmedName, organisation: organisation,
                                 icon: icon, colour: colour,
                                 emailRecipients: emailRecipients,
                                 subjectTitles: subjectTitles)
            context.insert(newGroup)
        }
        dismiss()
    }
}

#Preview {
    GroupEditView(group: nil)
        .modelContainer(PreviewData.container)
}
