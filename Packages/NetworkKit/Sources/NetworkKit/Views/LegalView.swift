import SwiftUI

/// The privacy policy and the terms of use.
struct LegalView: View {
    enum Kind { case privacy, terms }
    let kind: Kind

    var body: some View {
        List {
            switch kind {
            case .privacy:
                Section {
                    Text("How Network Monitor handles your information.").foregroundStyle(.secondary)
                }
                block("Your data", "Your networks and devices are saved in your own account. A scan sends them only to that account.")
                block("Permissions", "The app asks for Local Network access to see device addresses, and for Location only to read the name of your Wi-Fi network. Nothing is read unless you start a scan.")
                block("Sharing", "Nothing is sold or shared. Other people cannot see your networks or devices.")
                block("Changes", "This policy can change. The version shown in About is the one that applies.")
            case .terms:
                Section {
                    Text("The rules for using Network Monitor.").foregroundStyle(.secondary)
                }
                block("Acceptance", "By using Network Monitor you agree to these terms.")
                block("Your responsibility", "Only scan networks you own or are allowed to manage. Scanning someone else's network may be illegal.")
                block("No guarantee", "The app is provided as it is. A scan may miss devices or show them wrongly.")
                block("Liability", "The developer is not responsible for losses caused by the app, or by decisions made from what it shows.")
            }
        }
        .navigationTitle(kind == .privacy ? "Privacy Policy" : "Terms of Use")
    }

    private func block(_ title: LocalizedStringKey, _ body: LocalizedStringKey) -> some View {
        Section(title) { Text(body) }
    }
}
