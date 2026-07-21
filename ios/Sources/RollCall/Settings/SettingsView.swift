import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var context

    @AppStorage(Persistence.iCloudDefaultsKey) private var iCloudSync = false
    @AppStorage("appTextSize") private var textSizeRaw = TextSizePreference.system.rawValue

    // Backup / restore UI state.
    @State private var exportDocument: BackupDocument?
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var pendingImportData: Data?
    @State private var confirmRestore = false
    @State private var message: AlertMessage?
    @State private var showingRelaunchNote = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("iCloud sync", isOn: $iCloudSync)
                        .onChange(of: iCloudSync) { _, _ in showingRelaunchNote = true }
                } header: {
                    Text("Sync")
                } footer: {
                    Text("Syncs your groups and registers across your own devices using your private iCloud. Changing this takes effect after you relaunch the app.")
                }

                Section("Display") {
                    Picker("Text size", selection: $textSizeRaw) {
                        ForEach(TextSizePreference.allCases) { size in
                            Text(size.label).tag(size.rawValue)
                        }
                    }
                }

                Section {
                    Button {
                        exportBackup()
                    } label: {
                        Label("Back up to a file", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showingImporter = true
                    } label: {
                        Label("Restore from a file", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("Export everything to a JSON file, or restore from one. Restoring replaces all current data.")
                }

                Section {
                    Link(destination: URL(string: "https://ko-fi.com/st94410093")!) {
                        Label("Buy me a coffee", systemImage: "cup.and.saucer.fill")
                    }
                    .accessibilityHint("Opens a tip page in your browser")
                } header: {
                    Text("Support")
                } footer: {
                    Text("Roll Call is completely free and nothing is locked. If it's useful to you, a small tip is always appreciated — entirely optional.")
                }

                Section {
                    NavigationLink {
                        HelpView()
                    } label: {
                        Label("How to use Roll Call", systemImage: "questionmark.circle")
                    }
                    LabeledContent("Version", value: appVersion)
                }
            }
            .navigationTitle("Settings")
            .fileExporter(isPresented: $showingExporter,
                          document: exportDocument,
                          contentType: .json,
                          defaultFilename: defaultBackupName) { result in
                if case .failure(let error) = result {
                    message = AlertMessage(text: "Backup failed: \(error.localizedDescription)")
                }
            }
            .fileImporter(isPresented: $showingImporter,
                          allowedContentTypes: [.json]) { result in
                handleImport(result)
            }
            .alert("Replace all data?", isPresented: $confirmRestore, presenting: pendingImportData) { _ in
                Button("Replace", role: .destructive) { performRestore() }
                Button("Cancel", role: .cancel) { pendingImportData = nil }
            } message: { _ in
                Text("This will delete your current groups and registers and replace them with the backup.")
            }
            .alert("Relaunch needed", isPresented: $showingRelaunchNote) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Quit and reopen Roll Call for the iCloud sync change to take effect.")
            }
            .alert(item: $message) { msg in
                Alert(title: Text(msg.text))
            }
        }
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    private var defaultBackupName: String {
        "RollCall-Backup-\(RegisterExport.dateStamp(.now))"
    }

    private func exportBackup() {
        do {
            let data = try BackupService.export(from: context)
            exportDocument = BackupDocument(data: data)
            showingExporter = true
        } catch {
            message = AlertMessage(text: "Couldn't build backup: \(error.localizedDescription)")
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            // Security-scoped access for a user-picked file.
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                pendingImportData = try Data(contentsOf: url)
                confirmRestore = true
            } catch {
                message = AlertMessage(text: "Couldn't read file: \(error.localizedDescription)")
            }
        case .failure(let error):
            message = AlertMessage(text: "Import cancelled: \(error.localizedDescription)")
        }
    }

    private func performRestore() {
        guard let data = pendingImportData else { return }
        do {
            try BackupService.restoreReplacing(from: data, into: context)
            message = AlertMessage(text: "Restore complete.")
        } catch {
            message = AlertMessage(text: "Restore failed: \(error.localizedDescription)")
        }
        pendingImportData = nil
    }
}

private struct AlertMessage: Identifiable {
    let id = UUID()
    let text: String
}

struct HelpView: View {
    var body: some View {
        List {
            Section("Getting started") {
                helpRow("1. Create a group", "Tap + on the Groups tab. Pick a template or start blank.")
                helpRow("2. Add members", "Open a group → Members. Add one at a time, or paste a whole list.")
                helpRow("3. Take a register", "Open a group → Take Register. Mark who's present, then Save.")
            }
            Section("Reviewing attendance") {
                helpRow("History", "Every saved register is kept. See per-member attendance rates and who has missed recent sessions.")
                helpRow("Export", "From a saved register, email it or share a CSV.")
            }
            Section("VoiceOver") {
                helpRow("Marking", "Swipe up or down on a member to choose present, absent, late, or excused.")
                helpRow("Jump around", "Use the rotor to jump to “Not yet marked” or “Absent” members.")
                helpRow("Save quickly", "Two-finger double-tap (Magic Tap) saves the register.")
            }
        }
        .navigationTitle("Help")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func helpRow(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(body).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    SettingsView().modelContainer(PreviewData.container)
}
