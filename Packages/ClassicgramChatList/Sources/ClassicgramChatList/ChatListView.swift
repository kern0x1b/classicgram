import ClassicgramCore
import ClassicgramStyle
import SwiftUI

public struct ChatListView: View {
    private let model: ChatListModel
    private let onSelect: (Int64) -> Void

    public init(model: ChatListModel, onSelect: @escaping (Int64) -> Void = { _ in }) {
        self.model = model
        self.onSelect = onSelect
    }

    public var body: some View {
        ChatListScreen(content: model.content, actions: model.actions, onSelect: onSelect)
    }
}

public struct ChatListScreen: View {
    let content: ChatListContent
    let actions: ChatListActions
    let onSelect: (Int64) -> Void

    public init(
        content: ChatListContent,
        actions: ChatListActions,
        onSelect: @escaping (Int64) -> Void = { _ in }
    ) {
        self.content = content
        self.actions = actions
        self.onSelect = onSelect
    }

    public var body: some View {
        ClassicScreen(surface: .plain) {
            ClassicNavigationBar(title: ClassicBarTitle(ClassicgramText.resource("DialogList.Title"))) {
                EmptyView()
            } trailing: {
                EmptyView()
            }
        } content: {
            screenBody
        }
        .task {
            await actions.load()
        }
    }

    @ViewBuilder
    private var screenBody: some View {
        if case .failed(let message) = content.state {
            ClassicEmptyState(
                ClassicgramText.resource("ChatList.CouldNotLoadChats"),
                message: message,
                action: ClassicDialogAction(ClassicgramText.resource("Common.Retry")) {
                    Task { await actions.load() }
                }
            )
        } else if content.rows.isEmpty {
            if content.state == .loaded {
                ClassicEmptyState(
                    ClassicgramText.resource("DialogList.NoMessagesTitle"),
                    message: ClassicgramText.resource("DialogList.NoMessagesText")
                )
            } else {
                ProgressView()
                    .progressViewStyle(ClassicSpinnerStyle())
            }
        } else {
            rowsList
        }
    }

    private var rowsList: some View {
        List {
            ForEach(content.rows) { row in
                Button {
                    onSelect(row.id)
                } label: {
                    ChatListRow(row: row, downloadPhoto: actions.downloadPhoto)
                }
                .buttonStyle(ChatRowButtonStyle())
                .listRowInsets(EdgeInsets())
                .listRowBackground(ChatRowPlate())
                .onAppear {
                    if row.id == content.rows.last?.id, content.paging == .more {
                        Task { await actions.loadMore() }
                    }
                }
            }
            pagingFooter
        }
        .classicList()
    }

    @ViewBuilder
    private var pagingFooter: some View {
        switch content.paging {
        case .loading:
            ProgressView()
                .progressViewStyle(ClassicSpinnerStyle())
                .frame(maxWidth: .infinity)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        case .failed:
            Button {
                Task { await actions.loadMore() }
            } label: {
                Text(ClassicgramText.resource("Common.Retry"))
            }
            .buttonStyle(ClassicActionButtonStyle())
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        case .more, .exhausted:
            EmptyView()
        }
    }
}
