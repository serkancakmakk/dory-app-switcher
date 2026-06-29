import SwiftUI
import AppKit

/// View model backing the search palette.
final class PaletteViewModel: ObservableObject {
    @Published var query: String = "" {
        didSet { updateResults() }
    }
    @Published private(set) var results: [CatalogApp] = []
    @Published var selectedIndex: Int = 0

    private let catalog = AppCatalog()

    /// Callback invoked when the user picks an app (or cancels with nil).
    var onActivate: ((CatalogApp?) -> Void)?

    func prepare() {
        catalog.refresh()
        query = ""
        selectedIndex = 0
        updateResults()
    }

    func moveSelection(by delta: Int) {
        guard !results.isEmpty else { return }
        selectedIndex = (selectedIndex + delta + results.count) % results.count
    }

    func activateSelection() {
        guard results.indices.contains(selectedIndex) else {
            onActivate?(nil)
            return
        }
        onActivate?(results[selectedIndex])
    }

    func activate(_ app: CatalogApp) {
        onActivate?(app)
    }

    func cancel() {
        onActivate?(nil)
    }

    func icon(for app: CatalogApp) -> NSImage {
        catalog.icon(for: app)
    }

    private func updateResults() {
        results = catalog.filter(query)
        if selectedIndex >= results.count { selectedIndex = max(0, results.count - 1) }
    }
}

/// Spotlight-style palette: search field on top, ranked results below.
struct PaletteView: View {
    @ObservedObject var viewModel: PaletteViewModel

    var body: some View {
        VStack(spacing: 0) {
            PaletteSearchField(
                text: $viewModel.query,
                onMoveUp: { viewModel.moveSelection(by: -1) },
                onMoveDown: { viewModel.moveSelection(by: 1) },
                onSubmit: { viewModel.activateSelection() },
                onCancel: { viewModel.cancel() }
            )
            .padding(12)

            Divider()

            if viewModel.results.isEmpty {
                Text("No apps found")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(viewModel.results.enumerated()), id: \.element.id) { index, app in
                                PaletteRow(
                                    app: app,
                                    icon: viewModel.icon(for: app),
                                    isSelected: index == viewModel.selectedIndex
                                )
                                .id(index)
                                .onTapGesture { viewModel.activate(app) }
                            }
                        }
                        .padding(8)
                    }
                    .frame(height: 320)
                    .onChange(of: viewModel.selectedIndex) { newValue in
                        withAnimation(.easeOut(duration: 0.1)) {
                            proxy.scrollTo(newValue, anchor: .center)
                        }
                    }
                }
            }
        }
        .frame(width: 560)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct PaletteRow: View {
    let app: CatalogApp
    let icon: NSImage
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: icon)
                .resizable()
                .frame(width: 28, height: 28)
            Text(app.name)
                .font(.system(size: 14))
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.25) : Color.clear)
        )
        .contentShape(Rectangle())
    }
}
