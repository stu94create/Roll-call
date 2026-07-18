import Foundation
import SwiftData

// MARK: - SwiftData models
//
// CloudKit compatibility rules followed throughout:
//   • every stored property has a default value (or is optional),
//   • all relationships are optional,
//   • no `@Attribute(.unique)` constraints (CloudKit does not support them).
// This lets the exact same models run against a local store OR sync to the
// user's private CloudKit database with no code changes.

/// A group whose attendance you take: a class, team, club, cohort, etc.
@Model
final class Group {
    var id: UUID = UUID()
    var name: String = ""
    var organisation: String = ""
    /// SF Symbol name used as the group's icon.
    var icon: String = "person.3.fill"
    /// Raw value of a `ThemeColour`.
    var colourName: String = ThemeColour.blue.rawValue
    /// Comma/space/newline separated list of email recipients for the register.
    var emailRecipients: String = ""
    /// Reusable subject titles the user can pick when sending a register
    /// (e.g. "Monday Session", "Weekly Training").
    var subjectTitles: [String] = []
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \Member.group)
    var members: [Member]? = []

    @Relationship(deleteRule: .cascade, inverse: \Session.group)
    var sessions: [Session]? = []

    init(name: String = "",
         organisation: String = "",
         icon: String = "person.3.fill",
         colour: ThemeColour = .blue,
         emailRecipients: String = "",
         subjectTitles: [String] = []) {
        self.id = UUID()
        self.name = name
        self.organisation = organisation
        self.icon = icon
        self.colourName = colour.rawValue
        self.emailRecipients = emailRecipients
        self.subjectTitles = subjectTitles
        self.createdAt = .now
    }

    var colour: ThemeColour {
        get { ThemeColour(rawValue: colourName) ?? .blue }
        set { colourName = newValue.rawValue }
    }

    var sortedMembers: [Member] {
        (members ?? []).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var sortedSessions: [Session] {
        (sessions ?? []).sorted { $0.date > $1.date }
    }
}

/// A person who belongs to a group.
@Model
final class Member {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date.now

    var group: Group?

    @Relationship(deleteRule: .cascade, inverse: \AttendanceMark.member)
    var marks: [AttendanceMark]? = []

    init(name: String = "", group: Group? = nil) {
        self.id = UUID()
        self.name = name
        self.group = group
        self.createdAt = .now
    }
}

/// One saved register: who was marked what, for a group, on a date.
@Model
final class Session {
    var id: UUID = UUID()
    var date: Date = Date.now
    var subjectTitle: String = ""
    var note: String = ""

    var group: Group?

    @Relationship(deleteRule: .cascade, inverse: \AttendanceMark.session)
    var marks: [AttendanceMark]? = []

    init(date: Date = .now, subjectTitle: String = "", group: Group? = nil) {
        self.id = UUID()
        self.date = date
        self.subjectTitle = subjectTitle
        self.group = group
    }

    var allMarks: [AttendanceMark] { marks ?? [] }

    var presentCount: Int { allMarks.filter { $0.status.countsAsPresent }.count }
    var total: Int { allMarks.count }
}

/// How one member was marked in one session.
@Model
final class AttendanceMark {
    var id: UUID = UUID()
    /// Raw value of an `AttendanceStatus`.
    var statusRaw: String = AttendanceStatus.absent.rawValue

    var member: Member?
    var session: Session?

    init(status: AttendanceStatus = .absent, member: Member? = nil, session: Session? = nil) {
        self.id = UUID()
        self.statusRaw = status.rawValue
        self.member = member
        self.session = session
    }

    var status: AttendanceStatus {
        get { AttendanceStatus(rawValue: statusRaw) ?? .absent }
        set { statusRaw = newValue.rawValue }
    }
}
