import SwiftUI

/// The About page, laid out like the Wallet app's About.
struct AboutView: View {
    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    Image(systemName: "wifi.router.fill")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 84, height: 84)
                        .background(
                            LinearGradient(colors: [.indigo, .teal], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: .rect(cornerRadius: 19)
                        )
                        .accessibilityHidden(true)
                    Text("Network Monitor").font(.title2.bold())
                    Text("See who is on your networks.").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
            Section {
                LabeledContent("Version", value: version)
            }
            Section("What you can do") {
                Label("Scan your networks and see every device on them.", systemImage: "wifi")
                Label("Name devices and recognize them on any network.", systemImage: "tag")
                Label("See which devices are online and which left.", systemImage: "circle.dashed")
            }
            Section("Your data") {
                Text("Your networks and devices are stored in your own account. Nobody else can see them.")
            }
            Section("Developer") {
                Link("GitHub", destination: URL(string: "https://github.com/danny270793")!)
                Link("Website", destination: URL(string: "https://danny270793.github.io/")!)
                Link("YouTube", destination: URL(string: "https://www.youtube.com/channel/UC5MAQWU2s2VESTXaUo-ysgg")!)
                Link("LinkedIn", destination: URL(string: "https://www.linkedin.com/in/danny270793/")!)
            }
        }
        .navigationTitle("About")
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }
}
