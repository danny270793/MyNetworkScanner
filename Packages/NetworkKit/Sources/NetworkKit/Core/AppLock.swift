import Foundation
import LocalAuthentication
import Observation

/// Locks the app behind Face ID, Touch ID or the device passcode, when the user turns it on.
@MainActor
@Observable
public final class AppLock {
    public var isLocked = false

    public var enabled: Bool = UserDefaults.standard.bool(forKey: "biometricLock") {
        didSet { UserDefaults.standard.set(enabled, forKey: "biometricLock") }
    }

    /// Whether this device can check the owner (biometrics or passcode).
    public var available: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    public func lockIfNeeded() {
        if enabled { isLocked = true }
    }

    public func unlock() async {
        guard isLocked else { return }
        let context = LAContext()
        let passed = (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock Network Monitor")) ?? false
        if passed { isLocked = false }
    }
}
