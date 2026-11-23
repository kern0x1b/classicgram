import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {detailRows: {list: "item"}, recentRows: {list: "item"}, canPinMessages: "bool"},
  item: {rowId: "int64", title: "text", detail: "text", isEmpty: "bool", isRecent: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {canPinMessages: {bridge: "canPinMessages", args: []}},
  lists: {
    detailRows: {model: "NSDictionary", access: "dictionary", imports: ["TGTopicInfoFields.h"],
      fields: {rowId: {position: true}, title: {from: "title", via: "TGTopicInfoTitle"}, detail: {from: "detail", via: "TGTopicInfoDetail"},
        isEmpty: {from: "isEmpty", via: "TGTopicInfoFlag"}, isRecent: {from: "isRecent", via: "TGTopicInfoFlag"}}},
    recentRows: {model: "NSDictionary", access: "dictionary", imports: ["TGTopicInfoFields.h"],
      fields: {rowId: {position: true}, title: {from: "title", via: "TGTopicInfoTitle"}, detail: {from: "detail", via: "TGTopicInfoDetail"},
        isEmpty: {from: "isEmpty", via: "TGTopicInfoFlag"}, isRecent: {from: "isRecent", via: "TGTopicInfoFlag"}}},
  },
};

export default (
  <Screen title={{key: "Topics.TopicInfo"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.detailRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section header={{key: "Topics.Info.RecentMessagesHeader"}}>
      <FlatList data={dto.recentRows} keyExtractor="rowId">
        <Cell when={item.isEmpty} title={item.title} subtitle={item.detail} titleStyle="regular15" detailStyle="regular12" detailLines={1} tone="muted" />
        <Cell when={item.isRecent} title={item.title} subtitle={item.detail} titleStyle="regular15" detailStyle="regular12" detailLines={1} />
      </FlatList>
    </Section>
    <Section when={dto.canPinMessages}>
      <Cell title={{key: "Chat.PanelUnpinAllMessages"}} destructive onPress={delegate.unpinAll} />
    </Section>
  </Screen>
);
