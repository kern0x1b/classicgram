import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {zones: {list: "item"}},
  item: {zoneId: "text", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "TimeZoneSelection.Title"}} tableStyle="plain" fidelity="settings_grouped" revealsChecked>
    <Section>
      <FlatList data={dto.zones} keyExtractor="zoneId">
        <Cell title={item.title} detail={item.detail} accessory="checkmark" value={item.selected} onPress={{pick: true}} />
      </FlatList>
    </Section>
  </Screen>
);
