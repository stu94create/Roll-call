import SwiftUI
import SwiftData

/// A saved register, read-only, with a share/email button.
struct SessionDetailView: View {
    @Bindable var session: Session
    @State private var sharing = false
    @State private var mailing = false

    private var marks: [AttendanceMark] {
        session.allMarks.sorted {
            ($0.member?.name ?? "").localizedCaseInsensitiveCompare($1.member?.name ?? "") == .orderedAscending
        }
    }

    var body: some View {
        List {
            Section {
                LabeledContent("Date",
                               value: session.date.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                if let group = session.group, !group.name.isEmpty {
                    LabeledContent("Group", value: group.name)
                }
                if !session.subjectTitle.isEmpty {
                    LabeledContent("Subject", value: session.subjectTitle)
                }
                LabeledContent("Present", value: "\(session.presentCount) of \(session.total)")
            }

            Section("Attendance") {
                ForEach(marks) { mark in
                    HStack {
                        Image(systemName: mark.status.symbolName)
                            .foregroundStyle(mark.status.tint)
                            .accessibilityHidden(true)
                        Text(mark.member?.name ?? "Unknown")
                        Spacer()
                        Text(mark.status.label)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .navigationTitle("Register")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if MailComposeView.canSendMail {
                        Button {
                            mailing = true
                        } label: {
                            Label("Email register", systemImage: "envelope")
                        }
                    }
                    Button {
                        sharing = true
                    } label: {
                        Label("Share / Export", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
            }
        }
        .sheet(isPresented: $sharing) {
            ShareSheet(items: [RegisterExport.text(for: session)])
        }
        .sheet(isPresented: $mailing) {
            MailComposeView(
                recipients: RegisterExport.recipients(for: session),
                subject: RegisterExport.subject(for: session),
                body: RegisterExport.text(for: session),
                attachment: RegisterExport.csvAttachment(for: session)
            )
        }
    }
}

/// Per-member attendance across a group's sessions.
struct MemberHistoryView: View {
    let member: Member
    let group: Group

    private var history: [(session: Session, status: AttendanceStatus)] {
        AttendanceStats.marks(for: member, in: group)
    }

    var body: some View {
        List {
            Section {
                LabeledContent("Attendance rate",
                               value: AttendanceStats.percentString(AttendanceStats.rate(for: member, in: group)))
                LabeledContent("Sessions attended",
                               value: "\(history.filter { $0.status.countsAsPresent }.count) of \(history.count)")
            }

            Section("History") {
                if history.isEmpty {
                    Text("No sessions recorded yet.").foregroundStyle(.secondary)
                }
                ForEach(history, id: \.session.id) { entry in
                    HStack {
                        Image(systemName: entry.status.symbolName)
                            .foregroundStyle(entry.status.tint)
                            .accessibilityHidden(true)
                        Text(entry.session.date, format: .dateTime.weekday().day().month().year())
                        Spacer()
                        Text(entry.status.label).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .navigationTitle(member.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
