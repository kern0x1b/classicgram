import SwiftUI

struct ChatListRow: View {
    let row: ChatRow
    let downloadPhoto: @MainActor @Sendable (ChatPhoto) async -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            ChatAvatar(id: row.id, title: row.title, photo: row.photo, downloadPhoto: downloadPhoto)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(verbatim: row.title)
                        .font(ChatListPalette.title)
                        .foregroundStyle(ChatListPalette.titleColour)
                        .lineLimit(1)
                    if row.isMuted {
                        Image("DialogList_Muted", bundle: .module)
                            .resizable()
                            .frame(width: 10, height: 10)
                    }
                    Spacer(minLength: 0)
                    Text(verbatim: row.date)
                        .font(ChatListPalette.date)
                        .foregroundStyle(ChatListPalette.dateColour)
                        .lineLimit(1)
                }
                HStack(alignment: .bottom, spacing: 6) {
                    preview
                    Spacer(minLength: 0)
                    badge
                }
            }
        }
        .padding(.leading, 8)
        .padding(.trailing, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: ChatListPalette.rowHeight, alignment: .leading)
        .contentShape(Rectangle())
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
    private var badge: some View {
        if row.unreadCount > 0 || row.isMarkedUnread {
            UnreadBadge(text: row.unreadCount > 0 ? ChatPreview.unreadText(row.unreadCount) : "")
        } else if row.isPinned {
            PinBadge()
        }
    }
}

struct UnreadBadge: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(ChatListPalette.badge)
            .foregroundStyle(.white)
            .shadow(color: ChatListPalette.badgeShadow, radius: 0, x: 0, y: -1)
            .padding(.horizontal, 5)
            .frame(minWidth: ChatListPalette.badgeSize.width, minHeight: ChatListPalette.badgeSize.height)
            .background {
                Image("DialogListUnreadBadge", bundle: .module)
                    .resizable(capInsets: EdgeInsets(top: 10, leading: 13, bottom: 10, trailing: 13))
            }
    }
}

struct PinBadge: View {
    var body: some View {
        ZStack {
            Image("DialogListUnreadBadge", bundle: .module)
                .resizable(capInsets: EdgeInsets(top: 10, leading: 13, bottom: 10, trailing: 13))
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
