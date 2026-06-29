import SwiftUI

/// Launch-at-login, palette hotkey, and Accessibility permission controls.
struct GeneralTab: View {
    @EnvironmentObject private var store: ProfileStore
    @State private var launchAtLogin = LoginItemManager.isEnabled
    @State private var paletteCombo: KeyCombo?
    @State private var accessibilityTrusted = AccessibilityPermission.isTrusted

    var body: some View {
        Form {
            Section("Startup") {
                Toggle("Launch SwapApp at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        LoginItemManager.setEnabled(newValue)
                    }
            }

            Section("Search Palette") {
                HStack {
                    Text("Palette hotkey")
                    Spacer()
                    ShortcutRecorderView(combo: $paletteCombo) { newCombo in
                        store.setPaletteHotKey(newCombo)
                    }
                    .frame(width: 160)
                }
            }

            Section("Permissions") {
                HStack {
                    Image(systemName: accessibilityTrusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(accessibilityTrusted ? .green : .orange)
                    VStack(alignment: .leading) {
                        Text("Accessibility access")
                        Text("Required to cycle through an app's windows.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !accessibilityTrusted {
                        Button("Open Settings") {
                            AccessibilityPermission.requestIfNeeded()
                            AccessibilityPermission.openSystemSettings()
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            paletteCombo = store.activeProfile.paletteHotKey
            accessibilityTrusted = AccessibilityPermission.isTrusted
        }
    }
}
