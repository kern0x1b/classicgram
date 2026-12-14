import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {items: {list: "item"}},
  item: {itemId: "number", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "ItemList.Title"}} tableStyle="plain" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.items} keyExtractor="itemId">
        <Cell title={item.title} accessory="disclosure" onPress={{pick: true}} />
      </FlatList>
    </Section>
  </Screen>
);
