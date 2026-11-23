import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {labels: {list: "item"}},
  item: {title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "PhoneLabel.Title"}} tableStyle="grouped" fidelity="settings_grouped" leftItem={{title: {key: "Common.Cancel"}, onPress: {dismiss: true}}}>
    <Section>
      <FlatList data={dto.labels} keyExtractor="title">
        <Cell title={item.title} accessory="checkmark" value={item.selected} onPress={{pick: true}} />
      </FlatList>
    </Section>
  </Screen>
);
