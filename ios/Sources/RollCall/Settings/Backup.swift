import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Portable snapshot (JSON backup / restore)
//
// A device-independent representation of everything the app stores, so a user
// can back up to a JSON file and restore on another device even without iCloud.

struct BackupFile: Codable {
    var version = 1
    var exportedAt = Date.now
    var groups: [GroupDTO] = []
}

struct GroupDTO: Codable {
    var id: UUID
    var name: String
    var organisation: String
    var icon: String
    var colourName: String
    var emailRecipients: String
    var subjectTitles: [String]
    var members: [MemberDTO]
    var sessions: [SessionDTO]
}

struct MemberDTO: Codable {
    var id: UUID
    var name: String
}

struct SessionDTO: Codable {
    var id: UUID
    var date: Date
    var subjectTitle: String
    var note: String
    var marks: [MarkDTO]
}

struct MarkDTO: Codable {
    var memberId: UUID
    var statusRaw: String
}

enum BackupService {

    static func export(from context: ModelContext) throws -> Data {
        let groups = try context.fetch(FetchDescriptor<Group>())
        let dtos = groups.map { group -> GroupDTO in
            let members = group.sortedMembers
            return GroupDTO(
                id: group.id,
                name: group.name,
                organisation: group.organisation,
                icon: group.icon,
                colourName: group.colourName,
                emailRecipients: group.emailRecipients,
                subjectTitles: group.subjectTitles,
                members: members.map { MemberDTO(id: $0.id, name: $0.name) },
                sessions: group.sortedSessions.map { session in
                    SessionDTO(
                        id: session.id,
                        date: session.date,
                        subjectTitle: session.subjectTitle,
                        note: session.note,
                        marks: session.allMarks.compactMap { mark in
                            guard let memberId = mark.member?.id else { return nil }
                            return MarkDTO(memberId: memberId, statusRaw: mark.statusRaw)
                        }
                    )
                }
            )
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(BackupFile(groups: dtos))
    }

    /// Restore semantics: **replace** everything with the backup's contents.
    static func restoreReplacing(from data: Data, into context: ModelContext) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let file = try decoder.decode(BackupFile.self, from: data)

        // Wipe current data first.
        for group in try context.fetch(FetchDescriptor<Group>()) {
            context.delete(group)   // cascades to members, sessions, marks
        }

        // Rebuild from the snapshot, re-linking marks to members by id.
        for dto in file.groups {
            let group = Group(name: dto.name, organisation: dto.organisation,
                              icon: dto.icon,
                              colour: ThemeColour(rawValue: dto.colourName) ?? .blue,
                              emailRecipients: dto.emailRecipients,
                              subjectTitles: dto.subjectTitles)
            group.id = dto.id
            context.insert(group)

            var membersById: [UUID: Member] = [:]
            for m in dto.members {
                let member = Member(name: m.name, group: group)
                member.id = m.id
                context.insert(member)
                membersById[m.id] = member
            }

            for s in dto.sessions {
                let session = Session(date: s.date, subjectTitle: s.subjectTitle, group: group)
                session.id = s.id
                session.note = s.note
                context.insert(session)
                for mk in s.marks {
                    guard let member = membersById[mk.memberId] else { continue }
                    let mark = AttendanceMark(
                        status: AttendanceStatus(rawValue: mk.statusRaw) ?? .absent,
                        member: member, session: session)
                    context.insert(mark)
                }
            }
        }
    }
}

/// A JSON document for `.fileExporter`.
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
