import AppKit
import SwiftUI

/// One slice of the radial switcher.
struct RadialItem: Identifiable {
    let id: String          // bundle identifier
    let name: String
    let icon: NSImage
    let letter: Character   // quick-select key
}

/// View model for the radial menu. Holds the items, the highlighted index, and
/// the geometry used to lay them out as a ring/arc.
final class RadialMenuModel: ObservableObject {
    @Published var items: [RadialItem] = []
    @Published var selectedIndex: Int = 0

    /// Center of the ring in the overlay window's coordinate space (SwiftUI, top-left origin).
    @Published var center: CGPoint = .zero

    /// Distance from center to each tile.
    var radius: CGFloat = 160

    /// Active layout variation.
    var style: RadialSettings.Style = .arc

    /// Where on screen the menu is anchored (drives the opening direction).
    var position: RadialSettings.Position = .center

    /// Grid orientation (true = vertical column, false = horizontal row).
    var gridVertical = false

    /// The direction (radians) the fan/ring opens toward, based on `position`.
    /// SwiftUI y grows downward: -90° = up, +90° = down, 0° = right, 180° = left.
    var facingAngle: CGFloat {
        switch position {
        case .center, .bottom: return -(.pi / 2) // open upward
        case .top: return .pi / 2                // open downward
        case .left: return 0                     // open to the right
        case .right: return .pi                  // open to the left
        }
    }

    /// True when anchored to a screen edge (half-circle layout).
    var isEdge: Bool { position != .center }

    /// Drives the entrance animation (scale/fade in when shown).
    @Published var appeared = false

    /// Builds items from ranked apps and assigns unique quick-select letters.
    func configure(with apps: [CatalogApp]) {
        var used = Set<Character>()
        let fallback = Array("asdfghjklqwertyuiopzxcvbnm")
        var fallbackIndex = 0

        items = apps.map { app in
            let letter = RadialMenuModel.assignLetter(
                for: app.name, used: &used, fallback: fallback, fallbackIndex: &fallbackIndex
            )
            return RadialItem(
                id: app.bundleIdentifier,
                name: app.name,
                icon: NSWorkspace.shared.icon(forFile: app.url.path),
                letter: letter
            )
        }
        selectedIndex = items.isEmpty ? 0 : 0
    }

    func index(forLetter character: Character) -> Int? {
        let lower = Character(character.lowercased())
        return items.firstIndex { $0.letter == lower }
    }

    var selectedItem: RadialItem? {
        items.indices.contains(selectedIndex) ? items[selectedIndex] : nil
    }

    /// Position of item `i` around the ring at the given radius (defaults to the
    /// configured `radius`).
    func position(for index: Int, radius customRadius: CGFloat? = nil) -> CGPoint {
        let r = customRadius ?? radius
        let angle = angle(for: index)
        return CGPoint(
            x: center.x + r * cos(angle),
            y: center.y + r * sin(angle)
        )
    }

    /// Rotation that makes a petal point radially outward (upright at the top).
    func rotation(for index: Int) -> Angle {
        .radians(Double(angle(for: index) + .pi / 2))
    }

    /// Returns the item index nearest to a point (for mouse hover selection).
    func nearestIndex(to point: CGPoint) -> Int? {
        guard !items.isEmpty else { return nil }
        // Ignore points too close to the hub (dead zone).
        let dx = point.x - center.x, dy = point.y - center.y
        guard (dx * dx + dy * dy).squareRoot() > radius * 0.4 else { return nil }
        return (0..<items.count).min { a, b in
            distance(position(for: a), point) < distance(position(for: b), point)
        }
    }

    // MARK: - Layout math

    /// Angle (radians) of item `i` for the circle-based styles (arc & ring).
    /// The fan/ring is centered on `facingAngle`; at a screen edge it collapses
    /// to a half-circle hugging that edge.
    func angle(for index: Int) -> CGFloat {
        let n = max(items.count, 1)
        guard n > 1 else { return facingAngle }

        switch style {
        case .ring:
            if isEdge {
                // Half-ring fanned around the facing direction (flush to the edge).
                let sweep: CGFloat = .pi
                let start = facingAngle - sweep / 2
                let step = sweep / CGFloat(n - 1)
                return start + step * CGFloat(index)
            } else {
                // Near-full ring with a small gap opposite the facing direction.
                let gap: CGFloat = .pi / 5
                let sweep = (2 * .pi) - gap
                let start = facingAngle - sweep / 2
                let step = sweep / CGFloat(n)
                return start + step * CGFloat(index)
            }
        case .arc, .peacock, .grid:
            // Fan centered on the facing direction; narrower at edges.
            let cap: CGFloat = isEdge ? .pi : .pi * 1.7
            let sweep = min(CGFloat(n) * (.pi / 6), cap)
            let start = facingAngle - sweep / 2
            let step = sweep / CGFloat(n - 1)
            return start + step * CGFloat(index)
        }
    }

    /// Rotation of a peacock card (anchored at the pivot). Cards fan around the
    /// facing direction, like a hand of cards.
    func peacockAngle(for index: Int) -> Angle {
        let n = max(items.count, 1)
        // A card at rotation 0 points up; base aligns it with the facing direction.
        let baseDeg = Double(facingAngle + .pi / 2) * 180 / .pi
        guard n > 1 else { return .degrees(baseDeg) }
        let spread = min(Double(n - 1) * 16, 165) // up to ~165° total
        let step = spread / Double(n - 1)
        return .degrees(baseDeg - spread / 2 + step * Double(index))
    }

    /// Bottom-anchored position of a peacock card so its pivot sits at `center`.
    func peacockCardCenter(height: CGFloat) -> CGPoint {
        CGPoint(x: center.x, y: center.y - height / 2)
    }

    /// Position of grid cell `i`, laid out as a row or column centered on `center`.
    func gridPosition(for index: Int, cell: CGFloat, gap: CGFloat) -> CGPoint {
        let n = max(items.count, 1)
        let step = cell + gap
        let total = CGFloat(n) * cell + CGFloat(n - 1) * gap
        let start = -total / 2 + cell / 2
        let offset = start + CGFloat(index) * step
        return gridVertical
            ? CGPoint(x: center.x, y: center.y + offset)
            : CGPoint(x: center.x + offset, y: center.y)
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    private static func assignLetter(
        for name: String,
        used: inout Set<Character>,
        fallback: [Character],
        fallbackIndex: inout Int
    ) -> Character {
        for ch in name.lowercased() where ch.isLetter {
            if !used.contains(ch) {
                used.insert(ch)
                return ch
            }
        }
        while fallbackIndex < fallback.count {
            let ch = fallback[fallbackIndex]
            fallbackIndex += 1
            if !used.contains(ch) {
                used.insert(ch)
                return ch
            }
        }
        return "?"
    }
}
