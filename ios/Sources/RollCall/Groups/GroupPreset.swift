import Foundation

/// Light-touch quick-start templates so different kinds of user feel at home
/// immediately. A preset just seeds sensible defaults into the new-group form —
/// nothing is locked, everything stays editable.
struct GroupPreset: Identifiable {
    let id = UUID()
    let label: String
    let icon: String
    let colour: ThemeColour
    let subjectTitles: [String]

    static let all: [GroupPreset] = [
        GroupPreset(label: "Class", icon: "graduationcap.fill", colour: .blue,
                    subjectTitles: ["Morning Register", "Afternoon Register"]),
        GroupPreset(label: "Team", icon: "sportscourt.fill", colour: .green,
                    subjectTitles: ["Training", "Match Day"]),
        GroupPreset(label: "Club", icon: "star.fill", colour: .amber,
                    subjectTitles: ["Weekly Meeting"]),
        GroupPreset(label: "Coaching", icon: "figure.run", colour: .red,
                    subjectTitles: ["Session"]),
    ]
}
