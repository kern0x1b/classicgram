import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {canPauseAll: "bool", clearRows: {list: "item"}, downloadsHeader: "text", entryRows: {list: "item"}, hasEntries: "bool", isLoading: "bool", loadFailed: "bool", pauseAllTitle: "text", screenTitle: "text", showsLoadMore: "bool"},
  item: {detail: "text", rowId: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_leading" rightItem={{title: dto.pauseAllTitle, onPress: delegate.pauseAllTapped, enabled: dto.canPauseAll, bold: false}}>
    <Section header={dto.downloadsHeader} status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Stats.LoadFailed"}, failedWhen: dto.loadFailed, empty: {key: "Storage.NothingDownloaded"}}} hasMore={dto.showsLoadMore} onLoadMore={delegate.loadMoreDownloads}>
      <FlatList data={dto.entryRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="regular16" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.loadFailed} untitledHeader={14}>
      <Cell title={{key: "Common.Retry"}} onPress={delegate.retryPressed} />
    </Section>
    <Section when={dto.hasEntries} untitledHeader={14}>
      <FlatList data={dto.clearRows} keyExtractor="rowId">
        <Cell title={item.title} destructive onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
