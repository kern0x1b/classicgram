import ClassicgramCore
import ClassicgramStyle
import SwiftUI

struct ChatListRow: View {
    let row: ChatRow
    let downloadPhoto: @MainActor @Sendable (ChatPhoto) async -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            ChatAvatar(id: row.id, title: row.title, photo: row.photo, downloadPhoto: downloadPhoto)
                .overlay(alignment: .bottomTrailing) {
                    if row.isOnline {
                        OnlineDot()
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                titleLine
                HStack(alignment: .bottom, spacing: 6) {
                    preview
                    Spacer(minLength: 0)
                    badges
                }
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: ChatListPalette.rowHeight, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var titleLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if row.isGroup {
                Image(ClassicArt.dialogListGroupChatIcon)
            }
            Text(verbatim: row.title)
                .font(ChatListPalette.title)
                .foregroundStyle(row.isSecret ? ChatListPalette.secretColour : ChatListPalette.titleColour)
                .lineLimit(1)
            if let credibility = row.credibility {
                CredibilityMark(credibility: credibility)
            }
            if row.isPremium {
                Image(ClassicArt.premiumStar)
                    .resizable()
                    .frame(width: 16, height: 16)
            }
            if row.isMuted {
                Image(ClassicArt.dialogListMuted)
                    .resizable()
                    .frame(width: 10, height: 10)
            }
            Spacer(minLength: 0)
            statusIcon
            Text(verbatim: row.date)
                .font(ChatListPalette.date)
                .foregroundStyle(ChatListPalette.dateColour)
                .lineLimit(1)
                .layoutPriority(1)
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch row.status {
        case .read:
            Image(ClassicArt.dialogListRead)
        case .sent:
            Image(ClassicArt.dialogListSent)
        case .pending:
            Image(ClassicArt.dialogListPending)
        case .none, .failed:
            EmptyView()
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let draft = row.draftText {
            (Text(ClassicgramText.resource("DialogList.Draft")).foregroundStyle(ChatListPalette.draftColour) + Text(verbatim: " " + draft))
                .font(ChatListPalette.preview)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        } else {
            Text(verbatim: row.previewText)
                .font(ChatListPalette.preview)
                .foregroundStyle(ChatListPalette.previewColour)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
    }

    @ViewBuilder
    private var badges: some View {
        let showsUnread = row.unreadCount > 0 || row.isMarkedUnread
        if row.status == .failed {
            Image(ClassicArt.dialogErrorBadge)
        } else {
            HStack(spacing: 6) {
                if row.hasReaction {
                    ClassicBadge {
                        ReactionGlyph()
                            .fill(.white)
                            .frame(width: 16, height: 14)
                    }
                }
                if row.hasMention {
                    ClassicBadge {
                        Text(verbatim: "@")
                            .foregroundStyle(.white)
                    }
                }
                if showsUnread {
                    ClassicCountBadge(verbatim: row.unreadCount > 0 ? ChatPreview.unreadText(row.unreadCount) : "")
                } else if row.isPinned && !row.hasMention && !row.hasReaction {
                    ClassicBadge {
                        PinGlyph()
                            .fill(.white)
                            .frame(width: 12, height: 18)
                    }
                }
            }
        }
    }
}

struct ChatRowPlate: View {
    var body: some View {
        Image(ClassicArt.dialogListCell)
            .resizable(capInsets: EdgeInsets(top: 0, leading: 1, bottom: 0, trailing: 1))
    }
}

struct ChatRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .background {
                if configuration.isPressed {
                    Image(ClassicArt.dialogListCellHighlighted)
                        .resizable(capInsets: EdgeInsets(top: 0, leading: 1, bottom: 0, trailing: 1))
                }
            }
    }
}

struct OnlineDot: View {
    var body: some View {
        Circle()
            .fill(ClassicPalette.onlineDot)
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .frame(width: 14, height: 14)
            .offset(x: 4, y: 4)
    }
}

struct CredibilityMark: View {
    let credibility: ChatRowCredibility

    var body: some View {
        switch credibility {
        case .verified:
            Text(verbatim: "✓")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ChatListPalette.verifiedColour)
        case .scam:
            Text(verbatim: ClassicgramText.string("Message.ScamAccount").uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ChatListPalette.draftColour)
        case .fake:
            Text(verbatim: ClassicgramText.string("Message.FakeAccount").uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ChatListPalette.draftColour)
        }
    }
}

struct PinGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midX = rect.midX
        path.addEllipse(in: CGRect(x: midX - 3.5, y: 4, width: 7, height: 7))
        path.addRect(CGRect(x: midX - 5, y: 11, width: 10, height: 1.5))
        path.move(to: CGPoint(x: midX - 1.5, y: 12.5))
        path.addLine(to: CGPoint(x: midX + 1.5, y: 12.5))
        path.addLine(to: CGPoint(x: midX, y: 17))
        path.closeSubpath()
        return path
    }
}

struct ReactionGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midX = rect.midX
        let lobeY = rect.midY - 1.5
        path.addEllipse(in: CGRect(x: midX - 6, y: lobeY - 3, width: 6, height: 6))
        path.addEllipse(in: CGRect(x: midX, y: lobeY - 3, width: 6, height: 6))
        path.move(to: CGPoint(x: midX - 6, y: lobeY))
        path.addLine(to: CGPoint(x: midX + 6, y: lobeY))
        path.addLine(to: CGPoint(x: midX, y: lobeY + 6.5))
        path.closeSubpath()
        return path
    }
}
