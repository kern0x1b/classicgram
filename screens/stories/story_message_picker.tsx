import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {chatTitle: "text", messages: {list: "item"}},
  item: {rowId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {chatTitle: {bridge: "chatTitle", args: []}},
  list: {items: "messages", model: "TGMessagePresentation", access: "object", imports: ["TGMessagePresentation.h", "TGStoryMessageFields.h"],
    fields: {rowId: {position: true}, title: {from: "self", via: "TGStoryMessagePreview"}, subtitle: {from: "self", via: "TGStoryMessageStamp"}}},
};

export default (
  <Screen title={dto.chatTitle} tableStyle="grouped" fidelity="settings_grouped_tall"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPicker}}>
    <Section status={{loading: {key: "Story.Areas.LoadingMessages"}, empty: {key: "Story.Areas.NoMessage"}}}>
      <FlatList data={dto.messages} keyExtractor="rowId">
        <Cell title={item.title} subtitle={item.subtitle} titleLines={2} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
