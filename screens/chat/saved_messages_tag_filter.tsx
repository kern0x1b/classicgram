import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {messages: {list: "item"}, screenTitle: "text", canLoadMore: "bool"},
  item: {position: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, canLoadMore: {bridge: "canLoadMore", args: []}},
  list: {items: "messages", model: "TDMessage", access: "object", imports: ["TDMessage.h", "TGSavedMessagesTagFilterFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGSavedTagFilterTitle"}, subtitle: {from: "self", via: "TGSavedTagFilterSubtitle"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="media_list">
    <Section hasMore={dto.canLoadMore} onLoadMore={delegate.loadMoreMessages}>
      <FlatList data={dto.messages} keyExtractor="position">
        <Cell title={item.title} subtitle={item.subtitle} titleStyle="regular15" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
