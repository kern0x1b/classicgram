import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {shelves: {list: "item"}},
  item: {shelfId: "text", title: "text"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadShelves"}}},
};

export default (
  <Screen title={{key: "Shelf.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.shelves} keyExtractor="shelfId">
        <Cell title={item.title} accessory="checkmark" value={item.selected} onPress={{pick: true}} />
      </FlatList>
    </Section>
  </Screen>
);
