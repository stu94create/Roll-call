import Foundation

/// Derived attendance analytics. All values are computed from saved `Session`s;
/// nothing here is persisted, so history stays a pure function of the register
/// data.
enum AttendanceStats {

    /// One member's status in one session — a proper type (not a tuple) so it
    /// works cleanly with `ForEach` and key paths.
    struct Entry: Identifiable {
        let session: Session
        let status: AttendanceStatus
        var id: UUID { session.id }
    }

    /// A member's marks across a group's sessions, most recent first.
    static func marks(for member: Member, in group: Group) -> [Entry] {
        group.sortedSessions.compactMap { session in
            guard let mark = session.allMarks.first(where: { $0.member?.id == member.id }) else { return nil }
            return Entry(session: session, status: mark.status)
        }
    }

    /// Attendance rate in 0...1. Excused sessions are excluded from the
    /// denominator (a sanctioned absence shouldn't count against you); `nil`
    /// when there are no countable sessions yet.
    static func rate(for member: Member, in group: Group) -> Double? {
        let statuses = marks(for: member, in: group).map { $0.status }
        let countable = statuses.filter { $0 != .excused }
        guard !countable.isEmpty else { return nil }
        let attended = countable.filter { $0.countsAsPresent }.count
        return Double(attended) / Double(countable.count)
    }

    /// Whether the member was absent (not excused) for each of the last `n`
    /// sessions they had a mark in. Used to surface "missed the last N".
    static func missedLast(_ n: Int, member: Member, in group: Group) -> Bool {
        let recent = Array(marks(for: member, in: group).prefix(n)).map { $0.status }
        guard recent.count == n else { return false }
        return recent.allSatisfy { $0 == .absent }
    }

    /// Members of a group who have missed the last `n` sessions, worst first.
    static func membersMissingLast(_ n: Int, in group: Group) -> [Member] {
        group.sortedMembers.filter { missedLast(n, member: $0, in: group) }
    }

    /// Group-wide average attendance rate across members that have a rate.
    static func groupRate(_ group: Group) -> Double? {
        let rates = group.sortedMembers.compactMap { rate(for: $0, in: group) }
        guard !rates.isEmpty else { return nil }
        return rates.reduce(0, +) / Double(rates.count)
    }

    static func percentString(_ rate: Double?) -> String {
        guard let rate else { return "—" }
        return "\(Int((rate * 100).rounded()))%"
    }
}
