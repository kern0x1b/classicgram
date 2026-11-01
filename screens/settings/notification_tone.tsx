import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {tones: {list: "item"}},
  item: {toneId: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Notifications.TextTone"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "Notifications.ToneSectionFooter"}}>
      <FlatList data={dto.tones} keyExtractor="toneId">
        <Cell title={item.title} accessory="checkmark" value={item.selected} titleStyle="bold17" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
