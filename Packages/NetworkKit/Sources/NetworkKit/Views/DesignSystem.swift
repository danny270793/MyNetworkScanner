import SwiftUI

/// Shared pieces of the Liquid Glass look: glass cards, status dots and empty states.
enum Design {
    static let cardRadius: CGFloat = 24
    static let rowRadius: CGFloat = 16
}

extension View {
    /// A glass card that groups related content.
    func glassCard(tint: Color? = nil) -> some View {
        padding(18)
            .glassEffect(tint.map { .regular.tint($0) } ?? .regular, in: .rect(cornerRadius: Design.cardRadius))
    }
}

/// A green dot for online, a grey one for offline.
struct StatusDot: View {
    let isOnline: Bool

    var body: some View {
        Circle()
            .fill(isOnline ? Color.green : Color.secondary.opacity(0.5))
            .frame(width: 10, height: 10)
            .accessibilityLabel(isOnline ? "Online" : "Offline")
    }
}

/// A short text label on a glass capsule.
struct GlassChip: View {
    let title: LocalizedStringKey
    let systemImage: String
    var tint: Color?

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .glassEffect(tint.map { .regular.tint($0) } ?? .regular, in: .capsule)
    }
}
