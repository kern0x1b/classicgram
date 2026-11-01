import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {layouts: {list: "item"}},
  item: {layoutId: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Settings.ChatList"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "ChatSettings.ChatListLayoutFooter"}}>
      <FlatList data={dto.layouts} keyExtractor="layoutId">
        <Cell title={item.title} accessory="checkmark" value={item.selected} titleStyle="bold17" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
