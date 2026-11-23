import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {channels: {list: "item"}},
  item: {chatId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "channels", model: "NSDictionary", access: "dictionary", imports: ["TGOldChannelFields.h"],
    fields: {chatId: {from: "id", via: "TGOldChannelId"}, title: {from: "title", via: "TGOldChannelTitle"}, subtitle: {from: ["isChannel", "memberCount", "lastActivityDate"], via: "TGOldChannelSubtitle"}}},
};

export default (
  <Screen title={{key: "OldChannels.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "OldChannels.ChannelsHeader"}}>
      <FlatList data={dto.channels} keyExtractor="chatId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
