#if os(macOS)
import AppKit
import SwiftUI

/// Shown when the scan reached devices but macOS hid their MAC addresses. macOS has no
/// way to ask for Local Network access from inside an app, so this opens the settings page.
struct LocalNetworkHelp: View {
    let scanAgain: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.shield")
                .font(.system(size: 44, weight: .medium))
                .symbolRenderingMode(.hierarchical)
            Text("Allow Local Network access")
                .font(.title2.bold())
            Text("Devices answered, but macOS is hiding their addresses. Turn on Network Monitor in Privacy & Security, then Local Network, and scan again.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                Button {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Text("Open System Settings").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)

                Button {
                    dismiss()
                    scanAgain()
                } label: {
                    Text("Scan Again").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)

                Button("Close", role: .cancel) { dismiss() }
                    .buttonStyle(.plain)
            }
            .controlSize(.large)
        }
        .padding(28)
        .frame(width: 380)
    }
}
#endif
