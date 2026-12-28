import Foundation
import Observation
import SwiftUI

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system, en, es

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .system: "System default"
        case .en: "English"
        case .es: "Spanish"
        }
    }

    public var locale: Locale {
        self == .system ? .autoupdatingCurrent : Locale(identifier: rawValue)
    }
}

public enum AppTheme: String, CaseIterable, Identifiable, Sendable {
    case system, light, dark

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .system: "System default"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

public enum ScanInterval: Int, CaseIterable, Identifiable, Sendable {
    case off = 0, quarterHour = 15, halfHour = 30, hour = 60

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .off: "Off"
        case .quarterHour: "Every 15 minutes"
        case .halfHour: "Every 30 minutes"
        case .hour: "Every hour"
        }
    }

    public var seconds: TimeInterval? { self == .off ? nil : TimeInterval(rawValue * 60) }
}

/// The choices made under Appearance, kept on this device.
@MainActor
@Observable
public final class AppPreferences {
    public var language: AppLanguage = AppLanguage(rawValue: UserDefaults.standard.string(forKey: "language") ?? "") ?? .system {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "language") }
    }

    public var theme: AppTheme = AppTheme(rawValue: UserDefaults.standard.string(forKey: "theme") ?? "") ?? .system {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "theme") }
    }

    public var scanInterval: ScanInterval = {
        let stored = UserDefaults.standard.object(forKey: "scanInterval") as? Int
        return stored.flatMap(ScanInterval.init(rawValue:)) ?? .quarterHour
    }() {
        didSet { UserDefaults.standard.set(scanInterval.rawValue, forKey: "scanInterval") }
    }
}
