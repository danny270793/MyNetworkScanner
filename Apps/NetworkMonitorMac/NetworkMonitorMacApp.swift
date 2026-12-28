import CoreLocation
import NetworkKit
import SwiftUI

@main
struct NetworkMonitorMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model: AppModel
    @State private var location = LocationPermission()
    @Environment(\.openWindow) private var openWindow

    init() {
        let model = AppModel.live()
        model.startAutoScan()
        _model = State(initialValue: model)
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            RootView(model: model)
                .task { await NetworkScanner.requestLocalNetworkAccess() }
        }
        .defaultSize(width: 860, height: 640)
        .windowToolbarStyle(.unified)

        MenuBarExtra("Network Monitor", systemImage: "network") {
            if let last = model.lastScanDate {
                Text("Scanned \(last.formatted(.relative(presentation: .named)))")
            }
            Button("Scan Now") { Task { await model.scanNow(silent: true) } }
                .disabled(model.isWorking)
            Button("Open Network Monitor") {
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            }
            Divider()
            Button("Quit") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

/// macOS only shows the Wi-Fi name to apps that have Location permission. Asking once is enough.
final class LocationPermission: NSObject {
    private let manager = CLLocationManager()

    override init() {
        super.init()
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }
}
