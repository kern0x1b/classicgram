import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}, screenTitle: "text", statusText: "text", isLoadingWithoutRows: "bool"},
  item: {position: "int64", title: "text", detail: "text", isPlain: "bool", isTappable: "bool", isLevel: "bool", isLoadMore: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, statusText: {bridge: "statusText", args: []}, isLoadingWithoutRows: {bridge: "isLoadingWithoutRows", args: []}},
  list: {items: "rows", model: "NSDictionary", access: "dictionary", imports: ["TGPremiumListFields.h"],
    fields: {position: {position: true}, title: {from: "title", via: "TGPremiumListTitle"}, detail: {from: "detail", via: "TGPremiumListDetail"},
      isPlain: {from: "kind", via: "TGPremiumListIsPlain"}, isTappable: {from: "kind", via: "TGPremiumListIsTappable"},
      isLevel: {from: "kind", via: "TGPremiumListIsLevel"}, isLoadMore: {from: "kind", via: "TGPremiumListIsLoadMore"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoadingWithoutRows, empty: dto.statusText}}>
      <FlatList data={dto.rows} keyExtractor="position">
        <Cell when={item.isLoadMore} title={item.title} onPress={{select: true}} />
        <Cell when={item.isLevel} title={item.title} subtitle={item.detail} titleStyle="bold14" detailLines={1} tone="muted" />
        <Cell when={item.isTappable} title={item.title} subtitle={item.detail} titleStyle="regular16" detailLines={2} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isPlain} title={item.title} subtitle={item.detail} titleStyle="regular16" detailLines={2} />
      </FlatList>
    </Section>
  </Screen>
);
