import Foundation

/// A named collection of shortcuts plus the palette hotkey.
struct Profile: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var shortcuts: [AppShortcut]
    var paletteHotKey: KeyCombo?

    init(
        id: UUID = UUID(),
        name: String,
        shortcuts: [AppShortcut] = [],
        paletteHotKey: KeyCombo? = nil
    ) {
        self.id = id
        self.name = name
        self.shortcuts = shortcuts
        self.paletteHotKey = paletteHotKey
    }

    static func makeDefault() -> Profile {
        Profile(name: "Default", shortcuts: [], paletteHotKey: nil)
    }
}

/// Top-level persisted document: all profiles plus which one is active.
struct ProfileDocument: Codable {
    var profiles: [Profile]
    var activeProfileID: UUID

    static func makeDefault() -> ProfileDocument {
        let profile = Profile.makeDefault()
        return ProfileDocument(profiles: [profile], activeProfileID: profile.id)
    }
}
