import CoreLocation
import NetworkKit
import SwiftUI

@main
struct NetworkMonitorMacApp: App {
    @State private var model = AppModel.live()
    @State private var location = LocationPermission()

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .task { await NetworkScanner.requestLocalNetworkAccess() }
        }
        .defaultSize(width: 1100, height: 720)
        .windowToolbarStyle(.unified)
    }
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
