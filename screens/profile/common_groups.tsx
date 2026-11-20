import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {chats: {list: "item"}, isLoading: "bool", loadFailedNotice: "bool"},
  item: {chatId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {loadFailedNotice: {bridge: "loadFailedNotice", args: []}},
  list: {items: "chats", model: "NSDictionary", access: "dictionary", loading: "isLoading", imports: ["TGProfileStyle.h"],
    fields: {chatId: {from: "id", via: "TGProfileInt64"}, title: {from: "title", via: "TGProfileText"}}},
};

export default (
  <Screen title={{key: "UserInfo.GroupsInCommon"}} tableStyle="plain" fidelity="settings_grouped">
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "UserInfo.GroupsInCommonLoadFailed"}, failedWhen: dto.loadFailedNotice, empty: {key: "UserInfo.GroupsInCommonEmpty"}}}>
      <FlatList data={dto.chats} keyExtractor="chatId">
        <Cell title={item.title} accessory="avatar" chatId={item.chatId} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
