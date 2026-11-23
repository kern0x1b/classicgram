import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {viewers: {list: "item"}, statusText: "text"},
  item: {userId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {statusText: {bridge: "statusText", args: []}},
  list: {items: "viewers", model: "NSDictionary", access: "dictionary", imports: ["TGSeenByFields.h"],
    fields: {userId: {from: "id", via: "TGSeenByUserId"}, title: {from: "name", via: "TGSeenByName"}, subtitle: {from: "date", via: "TGSeenByTime"}}},
};

export default (
  <Screen title={{key: "Chat.SeenBy"}} tableStyle="plain" fidelity="settings_grouped">
    <Section footer={dto.statusText} status={{loading: {key: "Channel.NotificationLoading"}}}>
      <FlatList data={dto.viewers} keyExtractor="userId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="avatar" userId={item.userId} />
      </FlatList>
    </Section>
  </Screen>
);
