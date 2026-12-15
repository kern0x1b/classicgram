import SwiftUI

public struct ClassicComponentSheet: View {
    @State private var query = ""
    @State private var segment = ClassicSheetSegment.chats
    @State private var isToggleOn = true

    public init() {}

    public var body: some View {
        ClassicScreen(surface: .tiled) {
            ClassicNavigationBar(title: ClassicBarTitle(verbatim: "Components")) {
                Button {} label: { Text(verbatim: "Back") }
                    .buttonStyle(ClassicBackButtonStyle())
            } trailing: {
                Button {} label: { Text(verbatim: "Done") }
                    .buttonStyle(ClassicBarButtonStyle(role: .accent))
            }
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ClassicSectionHeader(verbatim: "Bar buttons")
                    HStack(spacing: 10) {
                        Button {} label: { Text(verbatim: "Edit") }
                            .buttonStyle(ClassicBarButtonStyle())
                        Button {} label: { Text(verbatim: "Done") }
                            .buttonStyle(ClassicBarButtonStyle(role: .accent))
                    }
                    .padding(.horizontal, ClassicMetrics.groupedInset)

                    ClassicSectionHeader(verbatim: "Search")
                    ClassicSearchField(text: $query, prompt: "Search")

                    ClassicSectionHeader(verbatim: "Segments")
                    ClassicSegmentedControl(
                        segments: [
                            ClassicSegment(.chats, title: "Chats"),
                            ClassicSegment(.calls, title: "Calls"),
                        ],
                        selection: $segment
                    )

                    ClassicSectionHeader(verbatim: "Rows")
                    VStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { index in
                            Button {} label: {
                                ClassicRowLabel("Notifications", value: index == 0 ? "On" : nil)
                            }
                            .buttonStyle(ClassicRowButtonStyle(position: ClassicRowPosition.at(index, of: 3)))
                            .background {
                                ClassicRowBackground(position: ClassicRowPosition.at(index, of: 3))
                            }
                        }
                    }
                    .padding(.horizontal, ClassicMetrics.groupedInset)

                    ClassicSectionHeader(verbatim: "Switch")
                    Toggle(isOn: $isToggleOn) {
                        Text(verbatim: "Sounds")
                    }
                    .toggleStyle(ClassicSwitchStyle(position: .single))
                    .padding(.horizontal, ClassicMetrics.groupedInset)

                    ClassicSectionHeader(verbatim: "Badges")
                    HStack(spacing: 10) {
                        ClassicCountBadge(verbatim: "2")
                        ClassicCountBadge(verbatim: "1200")
                        ClassicBadge {
                            Text(verbatim: "@")
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.horizontal, ClassicMetrics.groupedInset)

                    ClassicSectionHeader(verbatim: "Avatars")
                    HStack(spacing: 10) {
                        ClassicAvatar(side: 70, fill: Color(hex: 0x0F94ED), initials: "AS")
                        ClassicAvatar(side: 56, fill: Color(hex: 0xFF885E), initials: "PT")
                        ClassicAvatar(side: 40, fill: Color(hex: 0x6AC74F), initials: "WF")
                    }
                    .padding(.horizontal, ClassicMetrics.groupedInset)

                    ClassicSectionHeader(verbatim: "Spinner and action")
                    HStack(spacing: 16) {
                        ProgressView()
                            .progressViewStyle(ClassicSpinnerStyle())
                    }
                    .padding(.horizontal, ClassicMetrics.groupedInset)
                    Button {} label: { Text(verbatim: "Retry") }
                        .buttonStyle(ClassicActionButtonStyle())
                    Button {} label: { Text(verbatim: "Sign Out") }
                        .buttonStyle(ClassicActionButtonStyle(isDestructive: true))

                    ClassicSectionFooter(verbatim: "Footer text under a grouped section")
                }
                .padding(.bottom, 24)
            }
        }
    }
}

enum ClassicSheetSegment: Hashable, Sendable {
    case chats
    case calls
}

#Preview("Components") {
    ClassicComponentSheet()
}
