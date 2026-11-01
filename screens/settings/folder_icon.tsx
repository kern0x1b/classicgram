import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {icons: {list: "item"}},
  item: {iconId: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Folders.Icon"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.icons} keyExtractor="iconId">
        <Cell title={item.title} accessory="checkmark" value={item.selected} onPress={{pick: true}} />
      </FlatList>
    </Section>
  </Screen>
);
