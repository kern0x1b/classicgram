import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    diskTotal: "int64", diskFree: "int64", diskTelegramBytes: "object",
    statisticsFailed: "bool", detailFailed: "bool", showsRetry: "bool",
    isBusy: "bool", isWorking: "bool", clearingDrafts: "bool",
    sizeText: "text", filesText: "text", totalText: "text", freeText: "text",
    hasOverview: "bool", showsStatistics: "bool", showsChatSection: "bool",
    keepMediaText: "text", maxCacheText: "text", policyEnabled: "bool",
    downloadsDetailText: "text", canClear: "bool",
    typeRows: {list: "item"}, chatRows: {list: "item"}, clearRows: {list: "item"},
  },
  item: {
    identifier: "text", title: "text", detail: "text",
    isIndexing: "bool", isEmpty: "bool", isEntry: "bool", isPlain: "bool",
    isDisclosure: "bool", isFileActive: "bool", isFileInactive: "bool", isDrafts: "bool",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    diskTotal: {bridge: "diskTotal", args: []},
    diskFree: {bridge: "diskFree", args: []},
    diskTelegramBytes: {bridge: "diskTelegramBytes", args: []},
    statisticsFailed: {bridge: "statisticsFailed", args: []},
    detailFailed: {bridge: "detailFailed", args: []},
    showsRetry: {bridge: "showsRetry", args: []},
    isBusy: {bridge: "isBusy", args: []},
    isWorking: {bridge: "isWorking", args: []},
    clearingDrafts: {bridge: "clearingDrafts", args: []},
    sizeText: {bridge: "sizeText", args: []},
    filesText: {bridge: "filesText", args: []},
    totalText: {bridge: "totalText", args: []},
    freeText: {bridge: "freeText", args: []},
    hasOverview: {bridge: "hasOverview", args: []},
    showsStatistics: {bridge: "showsStatistics", args: []},
    showsChatSection: {bridge: "showsChatSection", args: []},
    keepMediaText: {bridge: "keepMediaText", args: []},
    maxCacheText: {bridge: "maxCacheText", args: []},
    policyEnabled: {bridge: "policyEnabled", args: []},
    downloadsDetailText: {bridge: "downloadsDetailText", args: []},
    canClear: {bridge: "canClear", args: []},
  },
  lists: {
    typeRows: {model: "NSDictionary", access: "dictionary", imports: ["TGStorageFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGStorageFieldText"},
        title: {from: "title", via: "TGStorageFieldText"},
        detail: {from: "detail", via: "TGStorageFieldText"},
        isIndexing: {from: "isIndexing", via: "TGStorageFieldBool"},
        isEmpty: {from: "isEmpty", via: "TGStorageFieldBool"},
        isEntry: {from: "isEntry", via: "TGStorageFieldBool"},
        isPlain: {from: "isPlain", via: "TGStorageFieldBool"},
        isDisclosure: {from: "isDisclosure", via: "TGStorageFieldBool"},
        isFileActive: {from: "isFileActive", via: "TGStorageFieldBool"},
        isFileInactive: {from: "isFileInactive", via: "TGStorageFieldBool"},
        isDrafts: {from: "isDrafts", via: "TGStorageFieldBool"},
      }},
    chatRows: {model: "NSDictionary", access: "dictionary", imports: ["TGStorageFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGStorageFieldText"},
        title: {from: "title", via: "TGStorageFieldText"},
        detail: {from: "detail", via: "TGStorageFieldText"},
        isIndexing: {from: "isIndexing", via: "TGStorageFieldBool"},
        isEmpty: {from: "isEmpty", via: "TGStorageFieldBool"},
        isEntry: {from: "isEntry", via: "TGStorageFieldBool"},
        isPlain: {from: "isPlain", via: "TGStorageFieldBool"},
        isDisclosure: {from: "isDisclosure", via: "TGStorageFieldBool"},
        isFileActive: {from: "isFileActive", via: "TGStorageFieldBool"},
        isFileInactive: {from: "isFileInactive", via: "TGStorageFieldBool"},
        isDrafts: {from: "isDrafts", via: "TGStorageFieldBool"},
      }},
    clearRows: {model: "NSDictionary", access: "dictionary", imports: ["TGStorageFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGStorageFieldText"},
        title: {from: "title", via: "TGStorageFieldText"},
        detail: {from: "detail", via: "TGStorageFieldText"},
        isIndexing: {from: "isIndexing", via: "TGStorageFieldBool"},
        isEmpty: {from: "isEmpty", via: "TGStorageFieldBool"},
        isEntry: {from: "isEntry", via: "TGStorageFieldBool"},
        isPlain: {from: "isPlain", via: "TGStorageFieldBool"},
        isDisclosure: {from: "isDisclosure", via: "TGStorageFieldBool"},
        isFileActive: {from: "isFileActive", via: "TGStorageFieldBool"},
        isFileInactive: {from: "isFileInactive", via: "TGStorageFieldBool"},
        isDrafts: {from: "isDrafts", via: "TGStorageFieldBool"},
      }},
  },
};

export default (
  <Screen title={{key: "Cache.Title"}} tableStyle="grouped" fidelity="settings_leading">
    <Section id="summary" header={{key: "Cache.Title"}}
      headerSlot={{type: "TGTableDiskUsageData", factory: "dataWithTotal:free:telegramBytes:", args: [dto.diskTotal, dto.diskFree, dto.diskTelegramBytes], height: 18}}
      status={{failed: {key: "Stats.LoadFailed"}, failedWhen: dto.statisticsFailed}}>
      <Cell id="summary.size" when={dto.showsStatistics} title={{key: "Storage.SizeOnDisk"}} detail={dto.sizeText} busy={dto.isBusy} />
      <Cell id="summary.files" when={dto.showsStatistics} title={{key: "PeerInfo.PaneFiles"}} detail={dto.filesText} busy={dto.isBusy} />
      <Cell id="summary.total" when={dto.hasOverview} title={{key: "Checkout.TotalAmount"}} detail={dto.totalText} />
      <Cell id="summary.free" title={{key: "ClearCache.StorageFree"}} detail={dto.freeText} />
      <Cell id="summary.retry" when={dto.showsRetry} title={{key: "Common.Retry"}} onPress={delegate.retryPressed} />
    </Section>
    <Section id="types" header={{key: "Cache.ByTypeHeader"}}
      status={{failed: {key: "Stats.LoadFailed"}, failedWhen: dto.detailFailed}}>
      <FlatList data={dto.typeRows} keyExtractor="identifier">
        <Cell id="types.indexing" when={item.isIndexing} title={item.title} detail={item.detail} tone="disabled" busy={true} />
        <Cell id="types.empty" when={item.isEmpty} title={item.title} detail={item.detail} tone="disabled" />
        <Cell id="types.entry" when={item.isEntry} title={item.title} detail={item.detail} onPress={{select: true}} />
        <Cell id="types.plain" when={item.isPlain} title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section id="chats" when={dto.showsChatSection} header={{key: "Cache.ByChatHeader"}}
      status={{failed: {key: "Stats.LoadFailed"}, failedWhen: dto.detailFailed}}>
      <FlatList data={dto.chatRows} keyExtractor="identifier">
        <Cell id="chats.indexing" when={item.isIndexing} title={item.title} detail={item.detail} tone="disabled" busy={true} />
        <Cell id="chats.entry" when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="policy" header={{key: "Cache.LimitsHeader"}}>
      <Cell id="policy.keep_media" title={{key: "Cache.KeepMedia"}} detail={dto.keepMediaText} onPress={delegate.keepMediaPressed} enabled={dto.policyEnabled} />
      <Cell id="policy.max_cache" title={{key: "Cache.MaximumCacheSize"}} detail={dto.maxCacheText} onPress={delegate.maxCachePressed} enabled={dto.policyEnabled} />
    </Section>
    <Section id="downloads" header={{key: "Cache.DownloadsHeader"}}>
      <Cell id="downloads.entry" title={{key: "DownloadList.ClearAlertTitle"}} detail={dto.downloadsDetailText} accessory="disclosure" onPress={delegate.openDownloads} />
    </Section>
    <Section id="clear" header={{key: "Cache.ClearNone"}}>
      <FlatList data={dto.clearRows} keyExtractor="identifier">
        <Cell id="clear.file" when={item.isFileActive} title={item.title} detail={item.detail} tone="destructive" enabled={dto.canClear} busy={dto.isWorking} onPress={{select: true}} />
        <Cell id="clear.fileOff" when={item.isFileInactive} title={item.title} detail={item.detail} enabled={dto.canClear} busy={dto.isWorking} onPress={{select: true}} />
        <Cell id="clear.drafts" when={item.isDrafts} title={item.title} detail={item.detail} tone="destructive" busy={dto.clearingDrafts} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="everything" untitledHeader={14} footer={{key: "Cache.ClearedMediaFooter"}}>
      <Cell id="everything.clear_all" title={{key: "StorageManagement.ClearAll"}} destructive enabled={dto.canClear} onPress={delegate.clearEverythingPressed} />
    </Section>
  </Screen>
);
