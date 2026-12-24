import NetworkKit
import SwiftUI

/// The iPhone and iPad app only reads what the Mac scans. It cannot scan the network itself.
@main
struct NetworkMonitorIOSApp: App {
    @State private var model = AppModel.live()

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
        }
    }
}
