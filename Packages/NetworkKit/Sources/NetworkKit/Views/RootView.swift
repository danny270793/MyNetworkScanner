import SwiftUI

/// The app's first screen: sign-in until an account is connected, then the networks and devices.
public struct RootView: View {
    @State private var model: AppModel
    @State private var editing: PresentedDevice?
    @State private var showingSettings = false
    @Environment(\.scenePhase) private var scenePhase

    public init(model: AppModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        // A ZStack, not a Group: a Group hands `.task` to whichever screen is showing, so
        // swapping the spinner for the list would cancel the loading that is still running.
        ZStack {
            switch model.phase {
            case .loading:
                ProgressView()
                    .controlSize(.large)
            case .signedOut:
                LoginView(model: model)
            case .signedIn:
                NavigationSplitView {
                    NetworkSidebar(model: model, showingSettings: $showingSettings)
                } detail: {
                    #if os(macOS)
                    // On Mac the settings pages open in the detail column, which is wide enough to read.
                    NavigationStack {
                        DeviceListView(model: model, editing: $editing)
                            .navigationDestination(isPresented: $showingSettings) {
                                SettingsView(model: model)
                            }
                    }
                    #else
                    DeviceListView(model: model, editing: $editing)
                    #endif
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
        .environment(\.locale, model.preferences.language.locale)
        .preferredColorScheme(model.preferences.theme.colorScheme)
        .task { await model.start() }
        .overlay {
            if model.appLock.isLocked {
                LockView(lock: model.appLock)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { model.appLock.lockIfNeeded() }
        }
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
