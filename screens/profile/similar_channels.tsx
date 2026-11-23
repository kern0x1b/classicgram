import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {chats: {list: "item"}, titleText: "text"},
  item: {chatId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {titleText: {bridge: "titleText", args: []}},
};

export default (
  <Screen title={dto.titleText} tableStyle="plain" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.chats} keyExtractor="chatId">
        <Cell title={item.title} accessory="avatar" chatId={item.chatId} onPress={{pick: true}} />
      </FlatList>
    </Section>
  </Screen>
);
