import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {chats: {list: "item"}, pickerTitle: "text", isLoadingChats: "bool", hasMoreChats: "bool", loadMoreFailed: "bool"},
  item: {chatId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {pickerTitle: {bridge: "pickerTitle", args: []}, isLoadingChats: {bridge: "isLoadingChats", args: []}, hasMoreChats: {bridge: "hasMoreChats", args: []}, loadMoreFailed: {bridge: "loadMoreFailedNotice", args: []}},
  list: {items: "chats", model: "NSDictionary", access: "dictionary", imports: ["TGFolderChatPickerFields.h"],
    fields: {chatId: {from: "id", via: "TGFolderChatPickerChatId"}, title: {from: "title", via: "TGFolderChatPickerTitle"}, subtitle: {from: "subtitle", via: "TGFolderChatPickerSubtitle"}}},
};

export default (
  <Screen title={dto.pickerTitle} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.finishPicking}}>
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoadingChats, failed: {key: "FoldersPicker.LoadMoreFailed"}, failedWhen: dto.loadMoreFailed, empty: {key: "FoldersPicker.NoChatsToChooseFrom"}}}
      hasMore={dto.hasMoreChats} onLoadMore={delegate.loadMoreChats}>
      <FlatList data={dto.chats} keyExtractor="chatId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="avatar" chatId={item.chatId} value={item.selected} onPress={{select: true}} />
      </FlatList>
      <Cell id="retry_load_more" title={{key: "Common.Retry"}} when={dto.loadMoreFailed} onPress={delegate.retryLoadMore} />
    </Section>
  </Screen>
);
