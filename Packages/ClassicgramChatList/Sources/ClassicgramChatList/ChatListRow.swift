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
                Image("DialogListGroupChatIcon", bundle: .module)
            }
            Text(verbatim: row.title)
                .font(ChatListPalette.title)
                .foregroundStyle(row.isSecret ? ChatListPalette.secretColour : ChatListPalette.titleColour)
                .lineLimit(1)
            if let credibility = row.credibility {
                CredibilityMark(credibility: credibility)
            }
            if row.isPremium {
                Image("PremiumStar", bundle: .module)
                    .resizable()
                    .frame(width: 16, height: 16)
            }
            if row.isMuted {
                Image("DialogList_Muted", bundle: .module)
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
            Image("DialogListRead", bundle: .module)
        case .sent:
            Image("DialogListSent", bundle: .module)
        case .pending:
            Image("DialogListPending", bundle: .module)
        case .none, .failed:
            EmptyView()
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let draft = row.draftText {
            (Text("DialogList.Draft").foregroundStyle(ChatListPalette.draftColour) + Text(verbatim: " " + draft))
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
            Image("DialogErrorBadge", bundle: .module)
        } else {
            HStack(spacing: 6) {
                if row.hasReaction {
                    ReactionBadge()
                }
                if row.hasMention {
                    MentionBadge()
                }
                if showsUnread {
                    UnreadBadge(text: row.unreadCount > 0 ? ChatPreview.unreadText(row.unreadCount) : "")
                } else if row.isPinned && !row.hasMention && !row.hasReaction {
                    PinBadge()
                }
            }
        }
    }
}

struct OnlineDot: View {
    var body: some View {
        Circle()
            .fill(ChatListPalette.onlineColour)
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
            Text(verbatim: String(localized: "Message.ScamAccount").uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ChatListPalette.draftColour)
        case .fake:
            Text(verbatim: String(localized: "Message.FakeAccount").uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ChatListPalette.draftColour)
        }
    }
}

struct BadgePlate: View {
    var body: some View {
        Image("DialogListUnreadBadge", bundle: .module)
            .resizable(capInsets: EdgeInsets(top: 10, leading: 13, bottom: 10, trailing: 13))
    }
}

struct UnreadBadge: View {
    let text: String

    var body: some View {
        ZStack {
            Text(verbatim: text)
                .offset(y: -1)
                .foregroundStyle(ChatListPalette.badgeShadow)
            Text(verbatim: text)
                .foregroundStyle(.white)
        }
        .font(ChatListPalette.badge)
        .padding(.horizontal, 5)
        .frame(minWidth: ChatListPalette.badgeSize.width, minHeight: ChatListPalette.badgeSize.height)
        .background { BadgePlate() }
    }
}

struct MentionBadge: View {
    var body: some View {
        ZStack {
            BadgePlate()
            Text(verbatim: "@")
                .font(ChatListPalette.badge)
                .foregroundStyle(.white)
        }
        .frame(width: ChatListPalette.badgeSize.width, height: ChatListPalette.badgeSize.height)
    }
}

struct ReactionBadge: View {
    var body: some View {
        ZStack {
            BadgePlate()
            ReactionGlyph()
                .fill(.white)
        }
        .frame(width: ChatListPalette.badgeSize.width, height: ChatListPalette.badgeSize.height)
    }
}

struct PinBadge: View {
    var body: some View {
        ZStack {
            BadgePlate()
            PinGlyph()
                .fill(.white)
        }
        .frame(width: ChatListPalette.badgeSize.width, height: ChatListPalette.badgeSize.height)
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
