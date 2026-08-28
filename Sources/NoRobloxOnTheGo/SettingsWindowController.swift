import AppKit
import SwiftUI
@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController(model: .shared)
    private var window: NSWindow?
    private let model: AppModel
    static let contentSize = NSSize(width: 740, height: 552)
    init(model: AppModel) {
        self.model = model
    }
    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: SettingsRootView().environmentObject(model))
            let w = NSWindow(
                contentRect: NSRect(origin: .zero, size: Self.contentSize),
                styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            w.contentViewController = hosting
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.title = "no roblox on the go settings"
            w.standardWindowButton(.zoomButton)?.isEnabled = false
            w.setFrame(NSRect(origin: w.frame.origin, size: Self.contentSize), display: false)
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}