import SwiftUI

/// Settings for the zero-config radial switcher (the headline feature).
struct RadialTab: View {
    @ObservedObject private var settings = RadialSettings.shared
    @State private var accessibilityTrusted = AccessibilityPermission.isTrusted

    var body: some View {
        Form {
            Section {
                Toggle("Enable radial switcher", isOn: $settings.enabled)
                Text("Hold the trigger and press Tab to fan out your most-used apps. Tab again to advance (⇧Tab to go back), type a letter to jump, or release to switch. No shortcuts to configure.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Trigger") {
                Picker("Trigger", selection: $settings.trigger) {
                    ForEach(RadialSettings.Trigger.allCases) { trigger in
                        Text(trigger.displayName).tag(trigger)
                    }
                }
                Text("⌘ Command + Tab replaces the system app switcher while enabled.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack {
                    Text("Open shortcut")
                    Spacer()
                    ShortcutRecorderView(combo: $settings.openHotKey) { _ in }
                        .frame(width: 160)
                }
                Text("Opens the switcher in click mode — select with the mouse, or type a letter. Click outside or press Esc to close.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Stepper("Apps shown: \(settings.maxApps)", value: $settings.maxApps, in: 4...16)
            }

            Section("Appearance") {
                Picker("Layout", selection: $settings.style) {
                    ForEach(RadialSettings.Style.allCases) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Position", selection: $settings.position) {
                    ForEach(RadialSettings.Position.allCases) { pos in
                        Text(pos.displayName).tag(pos)
                    }
                }
                .pickerStyle(.segmented)
                Text("Anchor the switcher to a screen edge (like AltTab). The grid layout flips to a column on the left/right.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Permissions") {
                HStack {
                    Image(systemName: accessibilityTrusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(accessibilityTrusted ? .green : .orange)
                    VStack(alignment: .leading) {
                        Text("Accessibility access")
                        Text("Required so SwapApp can detect the trigger key globally.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !accessibilityTrusted {
                        Button("Grant…") {
                            AccessibilityPermission.requestIfNeeded()
                            AccessibilityPermission.openSystemSettings()
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { accessibilityTrusted = AccessibilityPermission.isTrusted }
    }
}
