import type { ScreenContract } from "uigen";
import { Screen, SearchBar, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {footerText: "text", isSearching: "bool", resultRows: {list: "item"}},
  item: {rowId: "text", subtitle: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Business.Bot"}} tableStyle="grouped" fidelity="settings_grouped">
    <SearchBar placeholder={{key: "ChatbotSetup.BotSearchPlaceholder"}} onChangeText={delegate.setQuery} />
    <Section footer={dto.footerText} status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isSearching}}>
      <FlatList data={dto.resultRows} keyExtractor="rowId">
        <Cell title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
