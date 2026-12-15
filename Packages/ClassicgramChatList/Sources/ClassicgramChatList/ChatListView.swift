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

struct ChatListScreen: View {
    let content: ChatListContent
    let actions: ChatListActions
    let onSelect: (Int64) -> Void

    var body: some View {
        screenBody
            .navigationTitle("DialogList.Title")
            .task {
                await actions.load()
            }
    }

    @ViewBuilder
    private var screenBody: some View {
        if case .failed(let message) = content.state {
            ContentUnavailableView {
                Text("ChatList.CouldNotLoadChats")
            } description: {
                Text(verbatim: message)
            } actions: {
                Button("Common.Retry") {
                    Task { await actions.load() }
                }
            }
        } else if content.rows.isEmpty {
            if content.state == .loaded {
                ContentUnavailableView {
                    Text("DialogList.NoMessagesTitle")
                } description: {
                    Text("DialogList.NoMessagesText")
                }
            } else {
                ProgressView()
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
                .onAppear {
                    if row.id == content.rows.last?.id, content.paging == .more {
                        Task { await actions.loadMore() }
                    }
                }
            }
            pagingFooter
        }
        .listStyle(.plain)
    }

    @ViewBuilder
    private var pagingFooter: some View {
        switch content.paging {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)
        case .failed:
            Button("Common.Retry") {
                Task { await actions.loadMore() }
            }
            .frame(maxWidth: .infinity)
        case .more, .exhausted:
            EmptyView()
        }
    }
}
