import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {cacheIsLoading: "bool", cacheLoadFailed: "bool", canClear: "bool", fileCountText: "text", screenTitle: "text", showsStatistics: "bool", sizeText: "text", typeRows: {list: "item"}},
  item: {detail: "text", rowId: "int", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    cacheIsLoading: {bridge: "cacheIsLoading", args: []},
    cacheLoadFailed: {bridge: "cacheLoadFailed", args: []},
    canClear: {bridge: "canClear", args: []},
    fileCountText: {bridge: "fileCountText", args: []},
    screenTitle: {bridge: "screenTitle", args: []},
    showsStatistics: {bridge: "showsStatistics", args: []},
    sizeText: {bridge: "sizeText", args: []},
  },
  list: {items: "typeRows", model: "NSDictionary", access: "dictionary", imports: ["TGStorageChatFields.h"],
    fields: {detail: {from: "size", via: "TGStorageChatTypeSize"}, rowId: {position: true}, title: {from: "title", via: "TGStorageChatTypeTitle"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_leading">
    <Section header={{key: "Storage.CachedInThisChat"}}
      status={{failed: {key: "Stats.LoadFailed"}, failedWhen: dto.cacheLoadFailed}}>
      <Cell when={dto.showsStatistics} title={{key: "Storage.SizeOnDisk"}} detail={dto.sizeText} />
      <Cell when={dto.showsStatistics} title={{key: "PeerInfo.PaneFiles"}} detail={dto.fileCountText} />
      <Cell when={dto.cacheLoadFailed} title={{key: "Common.Retry"}} onPress={delegate.retryPressed} />
    </Section>
    <Section header={{key: "Cache.ByTypeHeader"}}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.cacheIsLoading, failed: {key: "Stats.LoadFailed"}, failedWhen: dto.cacheLoadFailed, empty: {key: "Storage.NoCachedMedia"}}}>
      <FlatList data={dto.typeRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section untitledHeader={14}>
      <Cell title={{key: "Conversation.ClearCache"}} destructive enabled={dto.canClear}
        onPress={{request: {call: delegate.clearCache, onSuccess: ["reload"], onFailure: ["reload"],
          confirm: {message: {key: "ClearCache.Description"}, button: {key: "Conversation.ClearCache"}}}}} />
    </Section>
  </Screen>
);
