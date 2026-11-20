import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component, Segmented } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}, screenTitle: "text", tabTitles: "texts", selectedTab: "int", commentText: "text", emptyText: "text", isLoading: "bool", hasMoreRows: "bool"},
  item: {position: "int64", title: "text", subtitle: "text", value: "text", badge: "text", destructive: "bool", isBadge: "bool", isSubtitle: "bool", isValueAction: "bool", isDisclosure: "bool", isValuePlain: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, tabTitles: {bridge: "tabTitles", args: []}, selectedTab: {bridge: "selectedTab", args: []}, commentText: {bridge: "commentText", args: []}, emptyText: {bridge: "emptyText", args: []}, isLoading: {bridge: "isLoading", args: []}, hasMoreRows: {bridge: "hasMoreRows", args: []}},
  list: {items: "rows", model: "NSDictionary", access: "dictionary", imports: ["TGStarsListFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGStarsListTitle"}, subtitle: {from: "self", via: "TGStarsListSubtitle"}, value: {from: "self", via: "TGStarsListValue"}, badge: {from: "self", via: "TGStarsListBadge"}, destructive: {from: "self", via: "TGStarsListDestructive"}, isBadge: {from: "self", via: "TGStarsListIsBadge"}, isSubtitle: {from: "self", via: "TGStarsListIsSubtitle"}, isValueAction: {from: "self", via: "TGStarsListIsValueAction"}, isDisclosure: {from: "self", via: "TGStarsListIsDisclosure"}, isValuePlain: {from: "self", via: "TGStarsListIsValuePlain"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Segmented placement="bar" background="list" inset={6} touch="up" style="pillTabs"
      items={dto.tabTitles} selected={dto.selectedTab} onChange={delegate.selectTab} />
    <Section footer={dto.commentText}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, empty: dto.emptyText}}
      hasMore={dto.hasMoreRows} onLoadMore={delegate.loadMoreRows}>
      <FlatList data={dto.rows} keyExtractor="position">
        <Component when={item.isBadge} data={{type: "TGTableBadgeRowData", factory: "dataWithTitle:badge:detail:destructive:", args: [item.title, item.badge, item.subtitle, item.destructive]}} height={51} onPress={{select: true}} />
        <Cell when={item.isSubtitle} title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
        <Cell when={item.isValueAction} title={item.title} detail={item.value} onPress={{select: true}} />
        <Cell when={item.isDisclosure} title={item.title} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isValuePlain} title={item.title} detail={item.value} />
      </FlatList>
    </Section>
  </Screen>
);
