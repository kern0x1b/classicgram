import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {screenTitle: "text", candidates: {list: "item"}},
  item: {position: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}},
  list: {items: "candidates", model: "TGMentionSuggestionRow", access: "object", imports: ["TGMentionSuggestionFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGMentionSuggestionTitle"}, subtitle: {from: "self", via: "TGMentionSuggestionSubtitle"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="settings_grouped" background="clear">
    <Section>
      <FlatList data={dto.candidates} keyExtractor="position">
        <Cell title={item.title} subtitle={item.subtitle} titleStyle="regular15" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
