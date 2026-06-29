import AppKit

/// Learns the user's habits: tracks how often and how recently each app is
/// activated, and produces a ranked list for the zero-config radial switcher.
final class UsageTracker {
    static let shared = UsageTracker()

    private struct Stat: Codable {
        var count: Int
        var lastUsed: Date
    }

    private var stats: [String: Stat] = [:]
    private let fileURL: URL

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.fileURL = support
            .appendingPathComponent("SwapApp", isDirectory: true)
            .appendingPathComponent("usage.json")
        load()
    }

    /// Records an activation, boosting the app's rank.
    func record(bundleIdentifier: String) {
        var stat = stats[bundleIdentifier] ?? Stat(count: 0, lastUsed: .distantPast)
        stat.count += 1
        stat.lastUsed = Date()
        stats[bundleIdentifier] = stat
        save()
    }

    /// Returns up to `limit` apps for the radial menu, ranked by a blend of
    /// frequency and recency. Currently-running regular apps are always included
    /// so the switcher is useful even before any history exists.
    func rankedApps(limit: Int) -> [CatalogApp] {
        var candidates: [String: CatalogApp] = [:]

        // Seed with running regular apps.
        for app in NSWorkspace.shared.runningApplications {
            guard app.activationPolicy == .regular,
                  let bundleID = app.bundleIdentifier,
                  bundleID != Bundle.main.bundleIdentifier,
                  let url = app.bundleURL else { continue }
            let name = app.localizedName ?? url.deletingPathExtension().lastPathComponent
            candidates[bundleID] = CatalogApp(bundleIdentifier: bundleID, name: name, url: url)
        }

        // Add historically used apps even if not currently running.
        for bundleID in stats.keys where candidates[bundleID] == nil {
            guard bundleID != Bundle.main.bundleIdentifier,
                  let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { continue }
            let name = url.deletingPathExtension().lastPathComponent
            candidates[bundleID] = CatalogApp(bundleIdentifier: bundleID, name: name, url: url)
        }

        let now = Date()
        return candidates.values
            .sorted { score(for: $0.bundleIdentifier, now: now) > score(for: $1.bundleIdentifier, now: now) }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: - Scoring

    /// Higher is better. Frequency plus an exponential recency bonus.
    private func score(for bundleID: String, now: Date) -> Double {
        guard let stat = stats[bundleID] else { return 0 }
        let frequency = Double(stat.count)
        let hoursSince = now.timeIntervalSince(stat.lastUsed) / 3600
        let recency = exp(-hoursSince / 24) * 5 // decays over ~a day
        return frequency + recency
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([String: Stat].self, from: data) else { return }
        stats = decoded
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(stats)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("SwapApp: failed to save usage: \(error)")
        }
    }
}
