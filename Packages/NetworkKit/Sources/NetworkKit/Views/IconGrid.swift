import SwiftUI

/// A grid of icons to choose from. The chosen one is tinted, so it stands out.
struct IconGrid<Option: IconOption>: View {
    let options: [Option]
    @Binding var selection: String

    private let columns = [GridItem(.adaptive(minimum: 84), spacing: 10)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(options) { option in
                let chosen = selection == option.id
                let style: Glass = chosen ? Glass.regular.tint(.accentColor) : Glass.regular
                Button {
                    selection = option.id
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: option.symbol)
                            .font(.title2)
                            .symbolRenderingMode(.hierarchical)
                        Text(LocalizedStringKey(option.label))
                            .font(.caption)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, minHeight: 70)
                    .padding(.vertical, 6)
                    .glassEffect(style, in: .rect(cornerRadius: Design.rowRadius))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}
