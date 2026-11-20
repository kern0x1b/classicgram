import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {categories: {list: "item"}},
  item: {subtitle: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "categories", model: "NSDictionary", access: "dictionary", imports: ["TGChatEventsCategoryFields.h"],
    fields: {title: {from: "title", via: "TGChatEventsCategoryTitle"}, subtitle: {from: "subtitle", via: "TGChatEventsCategorySubtitle"}}},
};

export default (
  <Screen title={{key: "ChatEvents.OtherActions"}} tableStyle="grouped" fidelity="plain_rows">
    <Section footer={{key: "ChatEvents.RarerActionsFooter"}}>
      <FlatList data={dto.categories} keyExtractor="title">
        <Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
