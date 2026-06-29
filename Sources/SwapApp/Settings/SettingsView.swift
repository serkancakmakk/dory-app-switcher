import SwiftUI

/// Root settings window with tabbed sections.
struct SettingsView: View {
    @EnvironmentObject private var store: ProfileStore

    var body: some View {
        TabView {
            RadialTab()
                .tabItem { Label("Radial", systemImage: "circle.grid.cross") }

            ShortcutsTab()
                .tabItem { Label("Shortcuts", systemImage: "keyboard") }

            GeneralTab()
                .tabItem { Label("General", systemImage: "gearshape") }

            ProfilesTab()
                .tabItem { Label("Profiles", systemImage: "person.crop.square.stack") }
        }
        .frame(width: 620, height: 460)
    }
}
