import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {sizeRows: {list: "item"}},
  item: {checked: "bool", rowId: "text", step: "int", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "ChatSettings.TextSize"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "Appearance.TextSizeFooter"}}>
      <FlatList data={dto.sizeRows} keyExtractor="rowId">
        <Cell title={item.title} accessory="checkmark" value={item.checked} titleStyle="bold17" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
