import SwiftUI
import Combine

@main
struct CostGraphApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Window("Settings", id: "settings") {
            SettingsView(costManager: appDelegate.costManager)
        }
        .windowResizability(.contentSize)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var popover: NSPopover!
    let costManager = CostManager()

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            updateStatusButton()
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover = NSPopover()
        popover.contentSize = NSSize(width: 220, height: 280)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: MenuBarView(costManager: costManager))

        Task { @MainActor in
            for await _ in costManager.$currentCost.values {
                updateStatusButton()
            }
        }
    }

    @MainActor
    func updateStatusButton() {
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "dollarsign.circle", accessibilityDescription: "Cost")
            image?.isTemplate = true
            button.image = image
            button.title = " " + costManager.menuBarLabel
            button.imagePosition = .imageLeading
        }
    }

    @objc func togglePopover() {
        if let button = statusItem.button {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                popover.contentViewController?.view.window?.makeKey()
            }
        }
    }
}
