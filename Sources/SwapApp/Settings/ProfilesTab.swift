import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Create, switch, delete, and import/export profiles.
struct ProfilesTab: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var newProfileName = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            List {
                ForEach(store.document.profiles) { profile in
                    HStack {
                        Image(systemName: profile.id == store.document.activeProfileID
                              ? "largecircle.fill.circle" : "circle")
                            .foregroundStyle(.tint)
                            .onTapGesture { store.setActiveProfile(profile.id) }
                        Text(profile.name)
                        Spacer()
                        Text("\(profile.shortcuts.count) shortcuts")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if store.document.profiles.count > 1 {
                            Button(role: .destructive) {
                                store.deleteProfile(profile.id)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .listStyle(.inset)

            Divider()

            HStack {
                TextField("New profile name", text: $newProfileName)
                    .frame(width: 180)
                Button("Add") {
                    let name = newProfileName.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    store.addProfile(named: name)
                    newProfileName = ""
                }
                Spacer()
                Button("Import…", action: importProfiles)
                Button("Export…", action: exportProfiles)
            }
            .padding(10)
        }
    }

    private func exportProfiles() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "SwapApp-Profiles.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.export(to: url)
        } catch {
            presentError(error)
        }
    }

    private func importProfiles() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.importDocument(from: url)
        } catch {
            presentError(error)
        }
    }

    private func presentError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.runModal()
    }
}
