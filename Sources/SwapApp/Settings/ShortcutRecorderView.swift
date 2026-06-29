import SwiftUI
import AppKit

/// A click-to-record control that captures a single `KeyCombo`.
struct ShortcutRecorderView: NSViewRepresentable {
    @Binding var combo: KeyCombo?
    var onChange: (KeyCombo?) -> Void

    func makeNSView(context: Context) -> RecorderButton {
        let button = RecorderButton()
        button.onCapture = { newCombo in
            combo = newCombo
            onChange(newCombo)
        }
        button.onClear = {
            combo = nil
            onChange(nil)
        }
        return button
    }

    func updateNSView(_ nsView: RecorderButton, context: Context) {
        nsView.combo = combo
        nsView.refreshTitle()
    }
}

/// NSButton that enters a "recording" state on click and captures the next key
/// combination. Right-click / option-click clears the binding.
final class RecorderButton: NSButton {
    var combo: KeyCombo?
    var onCapture: ((KeyCombo) -> Void)?
    var onClear: (() -> Void)?

    private var isRecording = false {
        didSet { refreshTitle() }
    }
    private var eventMonitor: Any?

    init() {
        super.init(frame: .zero)
        bezelStyle = .roundRect
        setButtonType(.momentaryPushIn)
        target = self
        action = #selector(beginRecording)
        refreshTitle()
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(greaterThanOrEqualToConstant: 120).isActive = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit { stopMonitor() }

    func refreshTitle() {
        if isRecording {
            title = "Press keys…"
        } else if let combo {
            title = combo.displayString
        } else {
            title = "Record Shortcut"
        }
    }

    @objc private func beginRecording() {
        guard !isRecording else { return }
        isRecording = true

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self, self.isRecording else { return event }

            if event.type == .keyDown {
                // Escape cancels; Delete clears.
                if event.keyCode == 53 { // esc
                    self.endRecording()
                    return nil
                }
                if event.keyCode == 51 { // delete
                    self.onClear?()
                    self.endRecording()
                    return nil
                }
                if let newCombo = KeyCombo(event: event) {
                    self.combo = newCombo
                    self.onCapture?(newCombo)
                    self.endRecording()
                    return nil
                }
            }
            return nil // swallow events while recording
        }
    }

    private func endRecording() {
        isRecording = false
        stopMonitor()
    }

    private func stopMonitor() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
    }
}
