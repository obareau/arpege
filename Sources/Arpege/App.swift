import AppKit
import SwiftUI

@main
struct ArpegeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup("Arpège") {
            ContentView(store: store)
                .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { Focus.clear() } }
                .frame(minWidth: 1180, minHeight: 760)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    store.seq.stop()
                    store.saveNow()
                }
        }
        .windowStyle(.hiddenTitleBar)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        // Taille de départ 1280 × 840. `defaultSize` n'existe qu'à partir de macOS 13 :
        // on règle la fenêtre à la main, une seule fois, et seulement si elle est
        // encore à sa taille minimale (une fenêtre déjà agrandie n'est pas touchée).
        DispatchQueue.main.async {
            let key = "fenetreDimensionnee"
            guard !UserDefaults.standard.bool(forKey: key),
                  let w = NSApp.windows.first(where: { $0.canBecomeMain }) else { return }
            UserDefaults.standard.set(true, forKey: key)
            if w.contentLayoutRect.width < 1150 {
                w.setContentSize(NSSize(width: 1280, height: 840))
                w.center()
            }
        }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
}
