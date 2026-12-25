import Foundation

/// A choice in an icon picker. The id is the SF Symbol name, which is what Supabase stores.
public protocol IconOption: Identifiable, Hashable, Sendable {
    var id: String { get }
    var symbol: String { get }
    var label: String { get }
}

/// Icons for a network, such as home or work.
public enum NetworkIcon: String, IconOption, CaseIterable {
    case house = "house.fill"
    case briefcase = "briefcase.fill"
    case office = "building.2.fill"
    case airplane = "airplane"
    case hotel = "bed.double.fill"
    case cafe = "cup.and.saucer.fill"
    case shop = "storefront.fill"
    case school = "graduationcap.fill"
    case car = "car.fill"
    case cabin = "tree.fill"
    case lab = "server.rack"
    case network = "wifi"

    public var id: String { rawValue }
    public var symbol: String { rawValue }

    public var label: String {
        switch self {
        case .house: "Home"
        case .briefcase: "Work"
        case .office: "Office"
        case .airplane: "Travel"
        case .hotel: "Hotel"
        case .cafe: "Café"
        case .shop: "Shop"
        case .school: "School"
        case .car: "Car"
        case .cabin: "Cabin"
        case .lab: "Lab"
        case .network: "Network"
        }
    }

    public static func from(_ raw: String) -> NetworkIcon {
        NetworkIcon(rawValue: raw) ?? .network
    }
}

/// Icons for a device, such as a PC or a tablet.
public enum DeviceIcon: String, IconOption, CaseIterable {
    case pc = "desktopcomputer"
    case laptop = "laptopcomputer"
    case tablet = "ipad"
    case phone = "iphone"
    case tv = "tv"
    case streamer = "tv.and.mediabox"
    case printer = "printer.fill"
    case router = "wifi.router.fill"
    case console = "gamecontroller.fill"
    case speaker = "hifispeaker.fill"
    case camera = "video.fill"
    case server = "server.rack"
    case other = "cube"

    public var id: String { rawValue }
    public var symbol: String { rawValue }

    public var label: String {
        switch self {
        case .pc: "PC"
        case .laptop: "Laptop"
        case .tablet: "Tablet"
        case .phone: "Phone"
        case .tv: "TV"
        case .streamer: "Streamer"
        case .printer: "Printer"
        case .router: "Router"
        case .console: "Console"
        case .speaker: "Speaker"
        case .camera: "Camera"
        case .server: "Server"
        case .other: "Other"
        }
    }

    public static func from(_ raw: String) -> DeviceIcon {
        DeviceIcon(rawValue: raw) ?? .other
    }
}
