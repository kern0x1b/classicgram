import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component, Segmented } from "uigen";

export const contract: ScreenContract = {
  content: {
    groups: {list: "item"},
    modeTitles: "texts",
    modeIndex: "int",
    clearTitle: "text",
    rightTitle: "text",
    hasCalls: "bool",
    isTabRoot: "bool",
    isLoading: "bool",
    didFail: "bool",
    emptyText: "text",
    canLoadMore: "bool"
  },
  item: {userId: "int64", group: "object", photo: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    modeTitles: {bridge: "modeTitles", args: []},
    modeIndex: {bridge: "modeIndex", args: []},
    clearTitle: {bridge: "clearTitle", args: []},
    rightTitle: {bridge: "rightTitle", args: []},
    hasCalls: {bridge: "hasCalls", args: []},
    isTabRoot: {bridge: "isTabRoot", args: []},
    isLoading: {bridge: "isLoading", args: []},
    didFail: {bridge: "didFail", args: []},
    emptyText: {bridge: "emptyText", args: []},
    canLoadMore: {bridge: "canLoadMore", args: []}
  },
  list: {items: "groups", model: "TGCallsRowModel", access: "object", imports: ["TGCallsRowModel.h", "TGCallsItem.h"],
    fields: {userId: {from: "userId"}, group: {from: "group"}, photo: {from: "photo"}}},
};

export default (
  <Screen title={{key: "Calls.TabTitle"}} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: dto.clearTitle, onPress: delegate.clearHistoryTapped, enabled: dto.hasCalls, visible: dto.isTabRoot}}
    rightItem={{title: dto.rightTitle, onPress: delegate.rightPressed, bold: false}}>
    <Segmented items={dto.modeTitles} selected={dto.modeIndex} onChange={delegate.selectMode} placement="top" style="buttonGroup" touch="up" />
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Calls.HistoryLoadFailed"}, failedWhen: dto.didFail, empty: dto.emptyText}}
      hasMore={dto.canLoadMore} onLoadMore={delegate.loadMore}>
      <FlatList data={dto.groups} keyExtractor="userId">
        <Component data={{type: "TGCallsItem", factory: "itemWithGroup:photo:", args: [item.group, item.photo]}} height={51} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
