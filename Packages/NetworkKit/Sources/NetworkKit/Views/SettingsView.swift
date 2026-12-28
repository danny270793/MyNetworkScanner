import StoreKit
import SwiftUI
#if os(macOS)
import AppKit
#endif

/// The settings screen, pushed from the gear button. It follows the Wallet app's settings.
struct SettingsView: View {
    let model: AppModel
    @State private var confirmSignOut = false
    @State private var changingEmail = false
    @State private var changingPassword = false
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        @Bindable var preferences = model.preferences
        Form {
            Section("Profile") {
                LabeledContent("Email", value: model.accountEmail ?? "")
                Button("Change email") { changingEmail = true }
                Button("Change password") { changingPassword = true }
            }

            Section("Security") {
                Toggle(isOn: Binding(
                    get: { model.appLock.enabled },
                    set: { model.appLock.enabled = $0 }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Face ID & fingerprint")
                        Text(model.appLock.available
                             ? "Ask for your face, fingerprint or passcode when the app opens."
                             : "Biometric unlock is not available on this device.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .disabled(!model.appLock.available && !model.appLock.enabled)
            }

            Section("Appearance") {
                Picker("Language", selection: $preferences.language) {
                    ForEach(AppLanguage.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
                }
                Picker("Theme", selection: $preferences.theme) {
                    ForEach(AppTheme.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
                }
            }

            #if os(macOS)
            Section {
                Picker("Scan automatically", selection: $preferences.scanInterval) {
                    ForEach(ScanInterval.allCases) { Text(LocalizedStringKey($0.label)).tag($0) }
                }
            } header: {
                Text("Scanning")
            } footer: {
                Text("Network Monitor keeps scanning from the menu bar after you close the window.")
            }

            Section {
                Button("Local Network Access") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork") {
                        NSWorkspace.shared.open(url)
                    }
                }
            } header: {
                Text("Permissions")
            } footer: {
                Text("Network Monitor needs Local Network access to see the addresses of the devices on your network.")
            }
            #endif

            Section("About") {
                NavigationLink("About") { AboutView() }
                Button("Rate the app") { requestReview() }
                NavigationLink("Privacy Policy") { LegalView(kind: .privacy) }
                NavigationLink("Terms of Use") { LegalView(kind: .terms) }
            }

            Section {
                Button("Sign Out", role: .destructive) { confirmSignOut = true }
                    .frame(maxWidth: .infinity)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .sheet(isPresented: $changingEmail) { ChangeEmailSheet(model: model) }
        .sheet(isPresented: $changingPassword) { ChangePasswordSheet(model: model) }
        .confirmationDialog("Sign out?", isPresented: $confirmSignOut) {
            Button("Sign Out", role: .destructive) {
                Task { await model.signOut() }
            }
        } message: {
            Text("You can sign in again at any time.")
        }
    }
}
