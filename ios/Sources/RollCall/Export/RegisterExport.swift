import Foundation

/// Builds the shareable representations of a saved register: a plain-text body
/// for email/share, a CSV file, a subject line, and the recipient list.
enum RegisterExport {

    struct Attachment {
        let data: Data
        let mimeType: String
        let fileName: String
    }

    /// A stable "yyyy-MM-dd" stamp, locale-independent, for filenames and CSV.
    private static let stampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func dateStamp(_ date: Date) -> String {
        stampFormatter.string(from: date)
    }

    static func subject(for session: Session) -> String {
        let groupName = session.group?.name ?? "Register"
        let date = session.date.formatted(.dateTime.day().month().year())
        if session.subjectTitle.isEmpty {
            return "\(groupName) — Register \(date)"
        }
        return "\(groupName) — \(session.subjectTitle) \(date)"
    }

    /// Parsed recipient addresses from the group's saved list.
    static func recipients(for session: Session) -> [String] {
        (session.group?.emailRecipients ?? "")
            .split(whereSeparator: { $0 == "," || $0 == ";" || $0 == "\n" || $0 == " " })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.contains("@") }
    }

    /// Human-readable register: present list, then absences, with a summary.
    static func text(for session: Session) -> String {
        let marks = session.allMarks.sorted {
            ($0.member?.name ?? "").localizedCaseInsensitiveCompare($1.member?.name ?? "") == .orderedAscending
        }
        var lines: [String] = []
        lines.append(subject(for: session))
        lines.append("")

        for status in AttendanceStatus.allCases {
            let names = marks.filter { $0.status == status }.compactMap { $0.member?.name }
            guard !names.isEmpty else { continue }
            lines.append("\(status.label) (\(names.count)):")
            lines.append(contentsOf: names.map { "  • \($0)" })
            lines.append("")
        }

        lines.append("Present: \(session.presentCount) of \(session.total)")
        return lines.joined(separator: "\n")
    }

    /// CSV with one row per member.
    static func csv(for session: Session) -> String {
        let marks = session.allMarks.sorted {
            ($0.member?.name ?? "").localizedCaseInsensitiveCompare($1.member?.name ?? "") == .orderedAscending
        }
        var rows = ["Name,Status,Date,Group,Subject"]
        let date = dateStamp(session.date)
        let group = csvEscape(session.group?.name ?? "")
        let subject = csvEscape(session.subjectTitle)
        for mark in marks {
            let name = csvEscape(mark.member?.name ?? "")
            rows.append("\(name),\(mark.status.label),\(date),\(group),\(subject)")
        }
        return rows.joined(separator: "\n")
    }

    static func csvAttachment(for session: Session) -> Attachment? {
        guard let data = csv(for: session).data(using: .utf8) else { return nil }
        let date = dateStamp(session.date)
        let safeGroup = (session.group?.name ?? "register")
            .replacingOccurrences(of: " ", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" }
        return Attachment(data: data, mimeType: "text/csv",
                          fileName: "\(safeGroup)-\(date).csv")
    }

    private static func csvEscape(_ value: String) -> String {
        guard value.contains(",") || value.contains("\"") || value.contains("\n") else { return value }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
