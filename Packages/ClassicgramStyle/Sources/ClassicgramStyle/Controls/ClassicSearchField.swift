import SwiftUI

public struct ClassicSearchField: View {
    @Binding private var text: String
    private let prompt: LocalizedStringResource

    public init(text: Binding<String>, prompt: LocalizedStringResource) {
        self._text = text
        self.prompt = prompt
    }

    public var body: some View {
        HStack(spacing: 6) {
            Image(ClassicArt.searchBarIcon)
            TextField(text: $text, prompt: Text(prompt)) {
                EmptyView()
            }
            .textFieldStyle(.plain)
            .font(ClassicFont.search)
            .foregroundStyle(ClassicPalette.primaryText)
        }
        .padding(.horizontal, 10)
        .frame(height: ClassicMetrics.searchHeight)
        .background {
            Image(ClassicArt.searchInputField)
                .resizable(capInsets: EdgeInsets(top: 15, leading: 15, bottom: 15, trailing: 15))
        }
        .padding(.horizontal, ClassicMetrics.groupedInset)
    }
}
