import type { ScreenContract } from "uigen";
import { Screen, SearchBar, SectionList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}, screenTitle: "text", filterTitle: "text", hasMore: "bool"},
  item: {identifier: "text", sectionTitle: "text", isFirst: "bool", isSpam: "bool", isEvent: "bool", isPlainEvent: "bool", isStatus: "bool", isRetry: "bool",
    title: "text", body: "text", date: "text", initials: "text", colourId: "int64", statusText: "text", height: "int"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, filterTitle: {bridge: "filterTitle", args: []}, hasMore: {bridge: "hasMore", args: []}},
  list: {items: "rows", model: "TGChatEventRowModel", access: "object", imports: ["TGChatEventRowModel.h"],
    fields: {identifier: {from: "identifier"}, sectionTitle: {from: "sectionTitle"}, isFirst: {from: "isFirst"}, isSpam: {from: "isSpam"}, isEvent: {from: "isEvent"}, isPlainEvent: {from: "isPlainEvent"}, isStatus: {from: "isStatus"}, isRetry: {from: "isRetry"},
      title: {from: "title"}, body: {from: "body"}, date: {from: "date"}, initials: {from: "initials"}, colourId: {from: "colourId"}, statusText: {from: "statusText"}, height: {from: "height"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="plain_rows"
    rightItem={{title: dto.filterTitle, onPress: delegate.filterPressed, bold: false}}>
    <SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.searchChanged} onSubmit={delegate.searchSubmitted} />
    <SectionList data={dto.rows} keyExtractor="identifier" sectionExtractor="sectionTitle"
      headerSlot={{type: "TGTableCategoryHeaderData", factory: "dataWithTitle:first:quiet:", args: [item.sectionTitle, item.isFirst, true], height: 26}}
      hasMore={dto.hasMore} onLoadMore={delegate.loadNextPage}>
      <Cell when={item.isSpam} title={item.title} onPress={{select: true}} />
      <Component when={item.isEvent}
        data={{type: "TGTableEventRowData", factory: "dataWithTitle:body:date:initials:colourId:selectable:", args: [item.title, item.body, item.date, item.initials, item.colourId, true]}}
        height={item.height} onPress={{select: true}} />
      <Component when={item.isPlainEvent}
        data={{type: "TGTableEventRowData", factory: "dataWithTitle:body:date:initials:colourId:selectable:", args: [item.title, item.body, item.date, item.initials, item.colourId, false]}}
        height={item.height} />
      <Component when={item.isStatus}
        data={{type: "TGTableMessageRowData", factory: "dataWithTitle:text:", args: [item.title, item.statusText]}}
        height={item.height} />
      <Cell when={item.isRetry} title={{key: "Common.Retry"}} onPress={{select: true}} />
    </SectionList>
  </Screen>
);
