import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {topics: {list: "item"}, screenTitle: "text"},
  item: {position: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}},
  list: {items: "topics", model: "TDDirectMessagesChatTopic", access: "object", imports: ["TDDirectMessagesChatTopic.h", "TGDirectMessagesFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGDirectMessagesTopicTitle"}, subtitle: {from: "self", via: "TGDirectMessagesTopicSubtitle"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="settings_grouped">
    <Section status={{loading: {key: "Channel.NotificationLoading"}, empty: {key: "ChatList.MonoforumEmptyText"}}}>
      <FlatList data={dto.topics} keyExtractor="position">
        <Cell title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="regular12" detailLines={1} onPress={{select: true}} onAccessoryPress={{accessory: true}} />
      </FlatList>
    </Section>
  </Screen>
);
