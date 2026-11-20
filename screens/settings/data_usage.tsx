import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {totalRows: {list: "item"}, mediaRows: {list: "item"}, callRows: {list: "item"},
    loadFailed: "bool", resetResultText: "text", hasUsage: "bool", isUsageLoading: "bool", resetFooter: "text"},
  item: {rowId: "int64", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {loadFailed: {bridge: "loadFailed", args: []}, resetResultText: {bridge: "resetResultText", args: []},
    hasUsage: {bridge: "hasUsage", args: []}, isUsageLoading: {bridge: "isUsageLoading", args: []},
    resetFooter: {bridge: "resetFooter", args: []}},
  lists: {
    totalRows: {model: "TGNetworkUsageBucket", access: "object", imports: ["TGNetworkUsage.h", "TGDataUsageFields.h"],
      fields: {rowId: {position: true}, title: {from: "title"}, detail: {from: "bytes", via: "TGDataUsageBytes"}}},
    mediaRows: {model: "TGNetworkUsageBucket", access: "object", imports: ["TGNetworkUsage.h", "TGDataUsageFields.h"],
      fields: {rowId: {position: true}, title: {from: "title"}, detail: {from: "bytes", via: "TGDataUsageBytes"}}},
    callRows: {model: "TGNetworkUsageBucket", access: "object", imports: ["TGNetworkUsage.h", "TGDataUsageFields.h"],
      fields: {rowId: {position: true}, title: {from: "title"}, detail: {from: "bytes", via: "TGDataUsageBytes"}}},
  },
};

export default (
  <Screen title={{key: "DataUsage.Header"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "Stats.Total"}}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isUsageLoading,
        failed: {key: "Stats.LoadFailed"}, failedWhen: dto.loadFailed}}>
      <FlatList data={dto.totalRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} />
      </FlatList>
    </Section>
    <Section when={dto.loadFailed} untitledHeader={14}>
      <Cell title={{key: "Common.Retry"}} onPress={delegate.retryPressed} />
    </Section>
    <Section when={dto.hasUsage} header={{key: "StorageManagement.TabMedia"}}>
      <FlatList data={dto.mediaRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} />
      </FlatList>
    </Section>
    <Section when={dto.hasUsage} header={{key: "Calls.TabTitle"}} footer={{key: "DataUsage.CallsSectionFooter"}}>
      <FlatList data={dto.callRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} />
      </FlatList>
    </Section>
    <Section when={dto.hasUsage} footer={dto.resetFooter}>
      <Cell title={{key: "NetworkUsageSettings.ResetStats"}} destructive
        onPress={{request: {call: delegate.resetUsage,
          confirm: {title: {key: "NetworkUsageSettings.ResetStats"},
            message: {key: "NetworkUsageSettings.ResetStatsConfirmation"}, button: {key: "Notifications.Reset"}},
          onSuccess: ["reload"], onFailure: ["alert"], alert: dto.resetResultText}}} />
    </Section>
  </Screen>
);
