import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {voters: {list: "item"}, screenTitle: "text", isLoading: "bool", didFail: "bool", canLoadMore: "bool"},
  item: {position: "int64", userId: "int64", chatId: "int64", isUser: "bool", isChat: "bool", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    isLoading: {bridge: "isLoading", args: []},
    didFail: {bridge: "didFail", args: []},
    canLoadMore: {bridge: "canLoadMore", args: []},
  },
  list: {items: "voters", model: "NSDictionary", access: "dictionary", imports: ["TGPollOptionVoterFields.h"],
    fields: {
      position: {position: true},
      userId: {from: "id", via: "TGPollOptionVoterUserId"},
      chatId: {from: "id", via: "TGPollOptionVoterChatId"},
      isUser: {from: "id", via: "TGPollOptionVoterIsUser"},
      isChat: {from: "id", via: "TGPollOptionVoterIsChat"},
      title: {from: "name", via: "TGPollOptionVoterName"},
    }},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="media_list" onRefresh={delegate.loadFirstPage}>
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading,
      failed: {key: "Chat.CouldNotLoadVoters"}, failedWhen: dto.didFail, empty: {key: "Chat.NoneYet"}}}
      hasMore={dto.canLoadMore} onLoadMore={delegate.loadMoreVoters}>
      <FlatList data={dto.voters} keyExtractor="position">
        <Cell when={item.isUser} title={item.title} accessory="avatar" userId={item.userId} />
        <Cell when={item.isChat} title={item.title} accessory="avatar" chatId={item.chatId} />
      </FlatList>
    </Section>
  </Screen>
);
