import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {senders: {list: "item"}, isLoading: "bool", loadFailedNotice: "bool", canLoadMore: "bool", loadMoreFailed: "bool"},
  item: {senderId: "int64", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {isLoading: {bridge: "isLoading", args: []}, loadFailedNotice: {bridge: "loadFailedNotice", args: []}, canLoadMore: {bridge: "canLoadMore", args: []}, loadMoreFailed: {bridge: "loadMoreFailed", args: []}},
  list: {items: "senders", model: "TGBlockedSender", access: "object", imports: ["TGBlockedSender.h", "TGBlockedUsersFields.h"],
    fields: {senderId: {from: "senderId"}, title: {from: "self", via: "TGBlockedUsersTitle"}, detail: {from: "self", via: "TGBlockedUsersDetail"}}},
};

export default (
  <Screen title={{key: "Settings.BlockedUsers"}} tableStyle="plain" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Add"}, onPress: delegate.addSender, bold: false}}>
    <Section footer={{key: "BlockedUsers.SwipeToUnblockFooter"}}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "BlockedUsers.LoadFailed"}, failedWhen: dto.loadFailedNotice, empty: {key: "BlockedUsers.EmptyFooter"}}}
      removeTitle={{key: "BlockedUsers.Unblock"}} onRemove={delegate.unblockSenderAt}
      hasMore={dto.canLoadMore} onLoadMore={delegate.loadMoreSenders}>
      <FlatList data={dto.senders} keyExtractor="senderId">
        <Cell title={item.title} subtitle={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} />
      </FlatList>
      <Cell id="retry_load_more" title={{key: "Common.Retry"}} when={dto.loadMoreFailed} onPress={delegate.retryLoadMore} />
    </Section>
  </Screen>
);
