import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}, screenTitle: "text", hasHeaders: "bool", hasPinned: "bool", canReorderPinned: "bool", hasChats: "bool", hasSearch: "bool", loadErrorText: "text", hasLoadError: "bool"},
  item: {identifier: "text", isHeader: "bool", isPinned: "bool", isChat: "bool", isSearch: "bool", data: "object", removeTitle: "text", canRemove: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, hasHeaders: {bridge: "hasHeaders", args: []},
    hasPinned: {bridge: "hasPinned", args: []}, canReorderPinned: {bridge: "canReorderPinned", args: []},
    hasChats: {bridge: "hasChats", args: []}, hasSearch: {bridge: "hasSearch", args: []},
    loadErrorText: {bridge: "loadErrorText", args: []}, hasLoadError: {bridge: "hasLoadError", args: []}},
  list: {items: "rows", model: "TGChatListRowModel", access: "object", imports: ["TGChatListRowModel.h"],
    fields: {identifier: {from: "identifier"}, isHeader: {from: "isHeader"}, isPinned: {from: "isPinned"},
      isChat: {from: "isChat"}, isSearch: {from: "isSearch"}, data: {from: "data"},
      removeTitle: {from: "removeTitle"}, canRemove: {from: "canRemove"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="plain_rows">
    <Section id="headers" when={dto.hasHeaders} untitledHeader={0} untitledFooter={0}>
      <FlatList data={dto.rows} keyExtractor="identifier">
        <Component when={item.isHeader} data={{type: "TGChatListRowData", factory: "dataWithModel:", args: [item.data]}} height={73} onPress={{select: true}} onDisplay={{display: true}} onEndDisplay={{endDisplay: true}} />
      </FlatList>
    </Section>
    <Section id="pinned" when={dto.hasPinned} untitledHeader={0} untitledFooter={0}>
      <FlatList data={dto.rows} keyExtractor="identifier">
        <Component when={item.isPinned} data={{type: "TGChatListRowData", factory: "dataWithModel:", args: [item.data]}} height={73} onPress={{select: true}} onDisplay={{display: true}} onEndDisplay={{endDisplay: true}} removeTitle={item.removeTitle} removable={item.canRemove} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section id="pinnedReorder" when={dto.canReorderPinned} untitledHeader={0} untitledFooter={0} onReorder={delegate.movePinned}>
      <FlatList data={dto.rows} keyExtractor="identifier">
        <Component when={item.isPinned} data={{type: "TGChatListRowData", factory: "dataWithModel:", args: [item.data]}} height={73} onPress={{select: true}} onDisplay={{display: true}} onEndDisplay={{endDisplay: true}} removeTitle={item.removeTitle} removable={item.canRemove} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section id="chats" when={dto.hasChats} untitledHeader={0} untitledFooter={0}>
      <FlatList data={dto.rows} keyExtractor="identifier">
        <Component when={item.isChat} data={{type: "TGChatListRowData", factory: "dataWithModel:", args: [item.data]}} height={73} onPress={{select: true}} onDisplay={{display: true}} onEndDisplay={{endDisplay: true}} removeTitle={item.removeTitle} removable={item.canRemove} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section id="search" when={dto.hasSearch} untitledHeader={0} untitledFooter={0}>
      <FlatList data={dto.rows} keyExtractor="identifier">
        <Component when={item.isSearch} data={{type: "TGChatListRowData", factory: "dataWithModel:", args: [item.data]}} height={73} onPress={{select: true}} onDisplay={{display: true}} onEndDisplay={{endDisplay: true}} />
      </FlatList>
    </Section>
    <Section id="loadMore" when={dto.hasLoadError} untitledHeader={0} untitledFooter={0}>
      <Cell title={dto.loadErrorText} titleStyle="default" />
      <Cell title={{key: "Common.Retry"}} onPress={delegate.retryLoadMore} />
    </Section>
  </Screen>
);
