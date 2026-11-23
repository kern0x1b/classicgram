import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {bots: {list: "item"}, countText: "text"},
  item: {userId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {countText: {bridge: "countText", args: []}},
};

export default (
  <Screen title={{key: "PeerInfo.PaneRecommendedBots"}} tableStyle="plain" fidelity="settings_grouped">
    <Section header={dto.countText} status={{loading: {key: "Chat.SimilarBotsLoading"}, failed: {key: "Chat.SimilarBotsLoadFailed"}, empty: {key: "Chat.NoSimilarBotsWereFound"}}}>
      <FlatList data={dto.bots} keyExtractor="userId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="avatar" userId={item.userId} onPress={{pick: true}} />
      </FlatList>
    </Section>
  </Screen>
);
