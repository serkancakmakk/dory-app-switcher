import SwiftUI
import AppKit

/// Lists and edits the per-app hotkeys in the active profile.
struct ShortcutsTab: View {
    @EnvironmentObject private var store: ProfileStore

    var body: some View {
        VStack(spacing: 0) {
            if store.activeProfile.shortcuts.isEmpty {
                emptyState
            } else {
                List {
                    ForEach(store.activeProfile.shortcuts) { shortcut in
                        ShortcutRow(shortcut: shortcut)
                            .environmentObject(store)
                    }
                }
                .listStyle(.inset)
            }

            Divider()

            HStack {
                Button {
                    addApp()
                } label: {
                    Label("Add App", systemImage: "plus")
                }
                Spacer()
                Text("Profile: \(store.activeProfile.name)")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
            .padding(10)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "keyboard")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No shortcuts yet")
                .font(.headline)
            Text("Add an app and assign a global hotkey to jump to it.")
                .foregroundStyle(.secondary)
                .font(.caption)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url,
              let bundle = Bundle(url: url),
              let bundleID = bundle.bundleIdentifier else { return }
        let name = url.deletingPathExtension().lastPathComponent

        // Avoid duplicates.
        guard !store.activeProfile.shortcuts.contains(where: { $0.bundleIdentifier == bundleID }) else { return }
        store.upsertShortcut(AppShortcut(bundleIdentifier: bundleID, displayName: name))
    }
}

/// A single editable shortcut row.
private struct ShortcutRow: View {
    @EnvironmentObject private var store: ProfileStore
    let shortcut: AppShortcut

    @State private var combo: KeyCombo?
    @State private var conflictName: String?

    init(shortcut: AppShortcut) {
        self.shortcut = shortcut
        _combo = State(initialValue: shortcut.keyCombo)
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: icon)
                .resizable()
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(shortcut.displayName)
                if let conflictName {
                    Text("Used by \(conflictName)")
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
            }

            Spacer()

            Toggle("Toggle", isOn: toggleBinding)
                .toggleStyle(.checkbox)
            Toggle("Cycle", isOn: cycleBinding)
                .toggleStyle(.checkbox)

            ShortcutRecorderView(combo: $combo) { newCombo in
                applyCombo(newCombo)
            }
            .frame(width: 140)

            Button(role: .destructive) {
                store.deleteShortcut(shortcut.id)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }

    private var icon: NSImage {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: shortcut.bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
        return NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil) ?? NSImage()
    }

    private var toggleBinding: Binding<Bool> {
        Binding(
            get: { shortcut.toggleEnabled },
            set: { var s = shortcut; s.toggleEnabled = $0; store.upsertShortcut(s) }
        )
    }

    private var cycleBinding: Binding<Bool> {
        Binding(
            get: { shortcut.cycleWindows },
            set: { var s = shortcut; s.cycleWindows = $0; store.upsertShortcut(s) }
        )
    }

    private func applyCombo(_ newCombo: KeyCombo?) {
        if let newCombo, let conflict = store.conflictingShortcut(for: newCombo, excluding: shortcut.id) {
            conflictName = conflict.displayName
        } else {
            conflictName = nil
        }
        var s = shortcut
        s.keyCombo = newCombo
        store.upsertShortcut(s)
    }
}
