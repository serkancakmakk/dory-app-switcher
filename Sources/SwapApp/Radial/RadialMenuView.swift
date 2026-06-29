import SwiftUI

/// The radial switcher overlay. Renders one of several layout variations
/// (arc, ring, peacock) over a full-screen transparent window.
struct RadialMenuView: View {
    @ObservedObject var model: RadialMenuModel
    var onActivate: (RadialItem) -> Void
    var onDismiss: () -> Void = {}

    var body: some View {
        ZStack {
            // Click-outside-to-dismiss layer (behind the tiles).
            Color.black.opacity(0.001)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { onDismiss() }

            switch model.style {
            case .peacock:
                peacock
            case .grid:
                grid
            case .arc, .ring:
                circular
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        // Entrance transition: subtle scale + fade in.
        .scaleEffect(model.appeared ? 1.0 : 0.92)
        .opacity(model.appeared ? 1.0 : 0.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.8), value: model.appeared)
    }

    // MARK: - Grid (AltTab-style strip)

    private var grid: some View {
        let cell: CGFloat = 96
        let gap: CGFloat = 14
        return ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
            GridCard(item: item, isSelected: index == model.selectedIndex, size: cell)
                .position(model.gridPosition(for: index, cell: cell, gap: gap))
                .onHover { if $0 { model.selectedIndex = index } }
                .onTapGesture { onActivate(item) }
        }
    }

    // MARK: - Arc / Ring (circle based)

    private var circular: some View {
        ZStack {
            ForEach(Array(model.items.enumerated()), id: \.element.id) { index, _ in
                Petal(isSelected: index == model.selectedIndex)
                    .frame(width: 74, height: 104)
                    .rotationEffect(model.rotation(for: index))
                    .position(model.position(for: index))
            }

            ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                IconLabel(item: item, isSelected: index == model.selectedIndex)
                    .position(model.position(for: index, radius: model.radius + 4))
                    .onHover { if $0 { model.selectedIndex = index } }
                    .onTapGesture { onActivate(item) }
            }

            // The hub label only fits when centered (edge modes hug the border).
            if !model.isEdge { hub }
        }
    }

    // MARK: - Peacock (hand of cards from one pivot)

    private var peacock: some View {
        let cardHeight: CGFloat = 230
        let cardCenter = model.peacockCardCenter(height: cardHeight)
        return ZStack {
            ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                PeacockCard(item: item, isSelected: index == model.selectedIndex)
                    .frame(width: 70, height: cardHeight)
                    .rotationEffect(model.peacockAngle(for: index), anchor: .bottom)
                    .position(cardCenter)
                    .zIndex(index == model.selectedIndex ? 1000 : Double(index))
                    .onHover { if $0 { model.selectedIndex = index } }
                    .onTapGesture { onActivate(item) }
            }
        }
    }

    // MARK: - Shared hub

    private var hub: some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 150, height: 150)
            Text(model.selectedItem?.name ?? "")
                .font(.system(size: 14, weight: .semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .lineLimit(2)
                .padding(.horizontal, 16)
        }
        .position(x: model.center.x, y: model.center.y)
    }
}

/// A fanned card behind an icon (arc/ring styles).
private struct Petal: View {
    let isSelected: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.regularMaterial))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(isSelected ? 0.85 : 0.18),
                                  lineWidth: isSelected ? 2 : 1)
            )
            .shadow(color: .black.opacity(0.3), radius: isSelected ? 12 : 5, y: 2)
    }
}

/// Upright app icon with a quick-select letter beneath it (arc/ring styles).
private struct IconLabel: View {
    let item: RadialItem
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 3) {
            Image(nsImage: item.icon)
                .resizable()
                .frame(width: 46, height: 46)
            Text(String(item.letter).uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
        }
        .scaleEffect(isSelected ? 1.22 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isSelected)
        .contentShape(Rectangle())
    }
}

/// A square app card for the AltTab-style grid.
private struct GridCard: View {
    let item: RadialItem
    let isSelected: Bool
    let size: CGFloat

    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: item.icon)
                .resizable()
                .frame(width: size * 0.5, height: size * 0.5)
            Text(item.name)
                .font(.system(size: 10, weight: .medium))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.primary)
        }
        .frame(width: size, height: size)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isSelected ? AnyShapeStyle(Color.accentColor.opacity(0.9)) : AnyShapeStyle(.regularMaterial))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(isSelected ? 0.9 : 0.15), lineWidth: isSelected ? 2 : 1)
        )
        .shadow(color: .black.opacity(0.3), radius: isSelected ? 12 : 5, y: 2)
        .scaleEffect(isSelected ? 1.08 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isSelected)
        .contentShape(Rectangle())
    }
}

/// A long card in the peacock layout: icon + letter near the top.
private struct PeacockCard: View {
    let item: RadialItem
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            Text(String(item.letter).uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
            Image(nsImage: item.icon)
                .resizable()
                .frame(width: 44, height: 44)
            Spacer()
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.regularMaterial))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(isSelected ? 0.85 : 0.18),
                              lineWidth: isSelected ? 2 : 1)
        )
        .shadow(color: .black.opacity(0.35), radius: isSelected ? 12 : 5, y: 2)
        .scaleEffect(isSelected ? 1.04 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.75), value: isSelected)
    }
}
