import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {themes: {list: "item"}},
  item: {isNamed: "bool", isNone: "bool", rowId: "int", subtitle: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "themes", model: "NSDictionary", access: "dictionary", imports: ["TGChatThemeFields.h"],
    fields: {rowId: {position: true}, title: {from: "name", via: "TGChatThemeTitle"}, subtitle: {from: "name", via: "TGChatThemeSubtitle"},
      isNone: {from: "name", via: "TGChatThemeIsNone"}, isNamed: {from: "name", via: "TGChatThemeIsNamed"}}},
};

export default (
  <Screen title={{key: "Conversation.Theme.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "Conversation.Theme.Footer"}}>
      <FlatList data={dto.themes} keyExtractor="rowId">
        <Cell when={item.isNone} title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} titleStyle="bold17" onPress={{select: true}} />
        <Cell when={item.isNamed} title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} titleStyle="regular24" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
