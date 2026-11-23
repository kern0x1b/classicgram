import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {footerText: "text", messages: {list: "item"}},
  item: {identifier: "text", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {footerText: {bridge: "footerText", args: []}},
  list: {items: "messages", model: "NSDictionary", access: "dictionary", imports: ["TGScheduledMessageFields.h"],
    fields: {identifier: {from: "self", via: "TGScheduledMessageIdentifier"}, title: {from: "self", via: "TGScheduledMessageStamp"}, subtitle: {from: "scheduledPreview", via: "TGScheduledMessagePreview"}}},
};

export default (
  <Screen title={{key: "VoiceOver.ScheduledMessages"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={dto.footerText}>
      <FlatList data={dto.messages} keyExtractor="identifier">
        <Cell title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="system" detailLines={2} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
