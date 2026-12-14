import type { ScreenContract } from "uigen";
import { Screen, Section, SectionList, SearchBar, Segmented, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    rows: {list: "item"},
    screenTitle: "text", scopeTitles: "texts", scope: "int",
    searchVisible: "bool", emptyTitle: "text", emptyImage: "object",
    hasMore: "bool", bannerVisible: "bool", bannerView: "object",
    loadFailed: "bool", loadFailedText: "text",
  },
  item: {messageId: "int64", sectionTitle: "text", title: "text", detail: "text",
    isGrid: "bool", isList: "bool", hasDetails: "bool", noDetails: "bool", rowData: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    scopeTitles: {bridge: "scopeTitles", args: []},
    scope: {bridge: "scope", args: []},
    searchVisible: {bridge: "searchVisible", args: []},
    emptyTitle: {bridge: "emptyTitle", args: []},
    emptyImage: {bridge: "emptyImage", args: []},
    hasMore: {bridge: "hasMore", args: []},
    bannerVisible: {bridge: "bannerVisible", args: []},
    bannerView: {bridge: "bannerView", args: []},
    loadFailed: {bridge: "loadFailed", args: []},
    loadFailedText: {bridge: "loadFailedText", args: []},
  },
  list: {items: "rows", model: "TGMediaRowModel", access: "object", imports: ["TGMediaRowModel.h", "TGMediaGridRowData.h", "TGTableHostedViewData.h"],
    fields: {
      messageId: {from: "messageId"}, sectionTitle: {from: "sectionTitle"},
      title: {from: "title"}, detail: {from: "detail"},
      isGrid: {from: "isGrid"}, isList: {from: "isList"},
      hasDetails: {from: "hasDetails"}, noDetails: {from: "noDetails"},
      rowData: {from: "rowData"},
    }},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="plain_rows"
    emptyState={{title: dto.emptyTitle, image: dto.emptyImage}}>
    <SearchBar when={dto.searchVisible} placeholder={{key: "Common.Search"}} onChangeText={delegate.queryChanged} onSubmit={delegate.runQuery} />
    <Section when={dto.bannerVisible} headerSlot={{type: "TGTableHostedViewData", factory: "dataWithView:height:", args: [dto.bannerView, 45], height: 45}} />
    <SectionList data={dto.rows} keyExtractor="messageId" sectionExtractor="sectionTitle"
      hasMore={dto.hasMore} onLoadMore={delegate.loadMore}>
      <Component when={item.isGrid} data={{type: "TGMediaGridRowData", factory: "dataWithRow:", args: [item.rowData]}} height={79} />
      <Cell when={item.hasDetails} title={item.title} subtitle={item.detail} onPress={{select: true}} onLongPress={{longPress: true}} />
      <Cell when={item.noDetails} title={item.title} subtitle={item.detail} onPress={{select: true}} />
    </SectionList>
    <Section when={dto.loadFailed}>
      <Cell title={{key: "Common.Retry"}} subtitle={dto.loadFailedText} onPress={delegate.retryLoadMore} />
    </Section>
    <Segmented placement="bar" edge="bottom" background="scope" inset={6} style="scopePlates" touch="down"
      items={dto.scopeTitles} selected={dto.scope} onChange={delegate.selectScope} />
  </Screen>
);
