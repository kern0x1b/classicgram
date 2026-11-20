import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {forwards: {list: "item"}, isLoading: "bool", didFail: "bool", canLoadMore: "bool"},
  item: {position: "int64", chatId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {isLoading: {bridge: "isLoading", args: []}, didFail: {bridge: "didFail", args: []}, canLoadMore: {bridge: "canLoadMore", args: []}},
  list: {items: "forwards", model: "NSDictionary", access: "dictionary", imports: ["TGPublicForwardFields.h"],
    fields: {position: {position: true}, chatId: {from: "chatId", via: "TGPublicForwardChatId"}, title: {from: "title", via: "TGPublicForwardTitle"}, subtitle: {from: "views", via: "TGPublicForwardViews"}}},
};

export default (
  <Screen title={{key: "Stats.PublicForwards"}} tableStyle="plain" fidelity="media_list" onRefresh={delegate.refresh}>
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Stats.LoadFailed"}, failedWhen: dto.didFail, empty: {key: "Chat.NoneYet"}}}
      hasMore={dto.canLoadMore} onLoadMore={delegate.loadMoreForwards}>
      <FlatList data={dto.forwards} keyExtractor="position">
        <Cell title={item.title} subtitle={item.subtitle} accessory="avatar" chatId={item.chatId} />
      </FlatList>
    </Section>
  </Screen>
);
