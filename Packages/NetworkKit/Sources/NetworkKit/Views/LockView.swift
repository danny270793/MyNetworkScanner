import SwiftUI

/// Covers the app until the owner passes Face ID, Touch ID or the passcode.
struct LockView: View {
    let lock: AppLock

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.fill")
                .font(.system(size: 44, weight: .medium))
                .symbolRenderingMode(.hierarchical)
            Text("Network Monitor is locked")
                .font(.title3.bold())
            Button("Unlock") {
                Task { await lock.unlock() }
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
        .ignoresSafeArea()
        .task { await lock.unlock() }
    }
}
