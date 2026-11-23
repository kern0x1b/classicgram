import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {commands: {list: "item"}},
  item: {command: "text", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "commands", model: "NSDictionary", access: "dictionary", imports: ["TGBotCommandFields.h"],
    fields: {command: {from: "command", via: "TGBotCommandName"}, title: {from: "command", via: "TGBotCommandTitle"}, subtitle: {from: "description", via: "TGBotCommandDescription"}}},
};

export default (
  <Screen title={{key: "Chat.Commands"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.commands} keyExtractor="command">
        <Cell title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
