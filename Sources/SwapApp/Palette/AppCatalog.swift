import AppKit

/// A discoverable application on disk or currently running.
struct CatalogApp: Identifiable, Hashable {
    var id: String { bundleIdentifier }
    let bundleIdentifier: String
    let name: String
    let url: URL

    static func == (lhs: CatalogApp, rhs: CatalogApp) -> Bool {
        lhs.bundleIdentifier == rhs.bundleIdentifier
    }
    func hash(into hasher: inout Hasher) { hasher.combine(bundleIdentifier) }
}

/// Discovers installed and running applications and provides fuzzy filtering.
final class AppCatalog {
    private(set) var apps: [CatalogApp] = []

    private let searchDirectories: [URL] = {
        let fm = FileManager.default
        var dirs = [
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: "/System/Applications"),
            URL(fileURLWithPath: "/System/Applications/Utilities")
        ]
        if let userApps = fm.urls(for: .applicationDirectory, in: .userDomainMask).first {
            dirs.append(userApps)
        }
        return dirs
    }()

    /// Rescans disk and running apps. Cheap enough to call when the palette opens.
    func refresh() {
        var found: [String: CatalogApp] = [:]

        for dir in searchDirectories {
            for url in appBundles(in: dir) {
                guard let bundle = Bundle(url: url),
                      let bundleID = bundle.bundleIdentifier else { continue }
                let name = url.deletingPathExtension().lastPathComponent
                found[bundleID] = CatalogApp(bundleIdentifier: bundleID, name: name, url: url)
            }
        }

        // Include running apps not picked up from the standard directories.
        for app in NSWorkspace.shared.runningApplications {
            guard app.activationPolicy == .regular,
                  let bundleID = app.bundleIdentifier,
                  let url = app.bundleURL,
                  found[bundleID] == nil else { continue }
            let name = app.localizedName ?? url.deletingPathExtension().lastPathComponent
            found[bundleID] = CatalogApp(bundleIdentifier: bundleID, name: name, url: url)
        }

        apps = found.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Returns apps matching `query` ranked by a simple subsequence fuzzy score.
    func filter(_ query: String, limit: Int = 12) -> [CatalogApp] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return Array(apps.prefix(limit)) }

        let scored = apps.compactMap { app -> (CatalogApp, Int)? in
            guard let score = AppCatalog.fuzzyScore(query: trimmed, in: app.name) else { return nil }
            return (app, score)
        }
        return scored
            .sorted { $0.1 > $1.1 }
            .prefix(limit)
            .map { $0.0 }
    }

    func icon(for app: CatalogApp) -> NSImage {
        NSWorkspace.shared.icon(forFile: app.url.path)
    }

    // MARK: - Helpers

    private func appBundles(in directory: URL) -> [URL] {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return entries.filter { $0.pathExtension == "app" }
    }

    /// Case-insensitive subsequence match. Higher score = better; nil = no match.
    /// Rewards contiguous runs and a prefix match.
    static func fuzzyScore(query: String, in candidate: String) -> Int? {
        let q = Array(query.lowercased())
        let c = Array(candidate.lowercased())
        var qi = 0
        var score = 0
        var streak = 0
        var firstMatch: Int?

        for (ci, ch) in c.enumerated() {
            guard qi < q.count else { break }
            if ch == q[qi] {
                if firstMatch == nil { firstMatch = ci }
                streak += 1
                score += 1 + streak // contiguous matches worth more
                qi += 1
            } else {
                streak = 0
            }
        }

        guard qi == q.count else { return nil }
        if firstMatch == 0 { score += 10 } // prefix bonus
        return score
    }
}
