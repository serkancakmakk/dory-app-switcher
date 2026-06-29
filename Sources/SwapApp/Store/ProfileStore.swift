import Foundation
import Combine

/// Loads, persists, and mutates the profile document. Posts `.profilesChanged`
/// whenever shortcuts or the active profile change so the hotkey layer can reload.
final class ProfileStore: ObservableObject {
    static let profilesChanged = Notification.Name("SwapApp.profilesChanged")

    @Published private(set) var document: ProfileDocument

    private let fileURL: URL

    init() {
        self.fileURL = ProfileStore.defaultFileURL()
        self.document = ProfileStore.load(from: fileURL) ?? .makeDefault()
    }

    // MARK: - Active profile

    var activeProfile: Profile {
        document.profiles.first { $0.id == document.activeProfileID }
            ?? document.profiles.first
            ?? Profile.makeDefault()
    }

    func setActiveProfile(_ id: UUID) {
        guard document.profiles.contains(where: { $0.id == id }) else { return }
        document.activeProfileID = id
        persistAndNotify()
    }

    // MARK: - Profile CRUD

    func addProfile(named name: String) {
        let profile = Profile(name: name)
        document.profiles.append(profile)
        document.activeProfileID = profile.id
        persistAndNotify()
    }

    func deleteProfile(_ id: UUID) {
        guard document.profiles.count > 1 else { return }
        document.profiles.removeAll { $0.id == id }
        if document.activeProfileID == id {
            document.activeProfileID = document.profiles[0].id
        }
        persistAndNotify()
    }

    func renameProfile(_ id: UUID, to name: String) {
        guard let index = document.profiles.firstIndex(where: { $0.id == id }) else { return }
        document.profiles[index].name = name
        persistAndNotify()
    }

    // MARK: - Shortcut CRUD (operate on the active profile)

    func upsertShortcut(_ shortcut: AppShortcut) {
        guard let pIndex = activeProfileIndex() else { return }
        if let sIndex = document.profiles[pIndex].shortcuts.firstIndex(where: { $0.id == shortcut.id }) {
            document.profiles[pIndex].shortcuts[sIndex] = shortcut
        } else {
            document.profiles[pIndex].shortcuts.append(shortcut)
        }
        persistAndNotify()
    }

    func deleteShortcut(_ id: UUID) {
        guard let pIndex = activeProfileIndex() else { return }
        document.profiles[pIndex].shortcuts.removeAll { $0.id == id }
        persistAndNotify()
    }

    func setPaletteHotKey(_ combo: KeyCombo?) {
        guard let pIndex = activeProfileIndex() else { return }
        document.profiles[pIndex].paletteHotKey = combo
        persistAndNotify()
    }

    /// Returns the shortcut already using `combo` (excluding `excluding`), if any.
    func conflictingShortcut(for combo: KeyCombo, excluding: UUID?) -> AppShortcut? {
        activeProfile.shortcuts.first { $0.keyCombo == combo && $0.id != excluding }
    }

    // MARK: - Import / Export

    func export(to url: URL) throws {
        let data = try ProfileStore.encoder.encode(document)
        try data.write(to: url, options: .atomic)
    }

    func importDocument(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let imported = try JSONDecoder().decode(ProfileDocument.self, from: data)
        guard !imported.profiles.isEmpty else { return }
        document = imported
        persistAndNotify()
    }

    func resetToDefault() {
        document = .makeDefault()
        persistAndNotify()
    }

    // MARK: - Internals

    private func activeProfileIndex() -> Int? {
        document.profiles.firstIndex { $0.id == document.activeProfileID }
    }

    private func persistAndNotify() {
        save()
        NotificationCenter.default.post(name: ProfileStore.profilesChanged, object: self)
        objectWillChange.send()
    }

    private func save() {
        do {
            let data = try ProfileStore.encoder.encode(document)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("SwapApp: failed to save profiles: \(error)")
        }
    }

    private static func load(from url: URL) -> ProfileDocument? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(ProfileDocument.self, from: data)
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    static func defaultFileURL() -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support
            .appendingPathComponent("SwapApp", isDirectory: true)
            .appendingPathComponent("profiles.json")
    }
}
