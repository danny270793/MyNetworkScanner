import SwiftUI

/// The app's first screen: sign-in until an account is connected, then the networks and devices.
public struct RootView: View {
    @State private var model: AppModel
    @State private var editing: PresentedDevice?

    public init(model: AppModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        Group {
            switch model.phase {
            case .loading:
                ProgressView()
                    .controlSize(.large)
            case .signedOut:
                LoginView(model: model)
            case .signedIn:
                NavigationSplitView {
                    NetworkSidebar(model: model)
                } detail: {
                    DeviceListView(model: model, editing: $editing)
                }
                .sheet(item: $editing) { presented in
                    DeviceEditorView(model: model, device: presented.device, ip: presented.ip)
                }
                #if os(macOS)
                .sheet(isPresented: Binding(
                    get: { model.needsLocalNetwork },
                    set: { model.needsLocalNetwork = $0 }
                )) {
                    LocalNetworkHelp { Task { await model.scanNow() } }
                }
                #endif
            }
        }
        .task { await model.start() }
        .alert("Network Monitor", isPresented: Binding(
            get: { model.message != nil },
            set: { if !$0 { model.message = nil } }
        )) {
            Button("OK", role: .cancel) { model.message = nil }
        } message: {
            Text(model.message ?? "")
        }
    }
}
