import type { ScreenContract } from "uigen";
import { Screen, SearchBar, Segmented, Section, SectionList, Component, Bar, Chips, Button } from "uigen";

export const contract: ScreenContract = {
  content: {
    rows: {list: "item"}, tags: {list: "item"},
    placeholder: "text", status: "text", segments: "texts", selected: "int", hasMore: "bool",
    filterVisible: "bool", filterHeight: "int", chatTypesVisible: "bool",
    chatTitles: "texts", chatType: "int",
    scopeTitle: "text", senderTitle: "text", scoped: "bool", showSender: "bool", senderSelected: "bool",
    hasTags: "bool", sheetTitle: "text", senderOptions: "texts",
  },
  item: {
    rowId: "text", sectionTitle: "text", first: "bool", clearable: "bool",
    isMessage: "bool", generic: "bool", removable: "bool", row: "object",
    title: "text", image: "object",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    placeholder: {bridge: "searchPlaceholder", args: []},
    status: {bridge: "searchStatusText", args: []},
    segments: {bridge: "scopeSegments", args: []},
    selected: {bridge: "scopeIndex", args: []},
    hasMore: {bridge: "hasMore", args: []},
    filterVisible: {bridge: "filterVisible", args: []},
    filterHeight: {bridge: "filterHeight", args: []},
    chatTypesVisible: {bridge: "chatTypesVisible", args: []},
    chatTitles: {bridge: "chatTitles", args: []},
    chatType: {bridge: "chatTypeIndex", args: []},
    scopeTitle: {bridge: "scopeTitle", args: []},
    senderTitle: {bridge: "senderTitle", args: []},
    scoped: {bridge: "isScoped", args: []},
    showSender: {bridge: "showSender", args: []},
    senderSelected: {bridge: "senderSelected", args: []},
    hasTags: {bridge: "hasTags", args: []},
    sheetTitle: {bridge: "sheetTitle", args: []},
  },
  sheets: {senderOptions: {bridge: "senderOptions", args: []}},
  lists: {
    rows: {model: "TGSearchRowModel", access: "object", imports: ["TGSearchRowModel.h"],
      fields: {
        rowId: {from: "rowId"}, sectionTitle: {from: "sectionTitle"}, first: {from: "first"},
        clearable: {from: "clearable"}, isMessage: {from: "isMessage"}, generic: {from: "generic"},
        removable: {from: "removable"}, row: {from: "row"}, title: {from: "title"}, image: {from: "image"},
      }},
    tags: {model: "TGSearchRowModel", access: "object", imports: ["TGSearchRowModel.h"],
      fields: {
        rowId: {from: "rowId"}, sectionTitle: {from: "sectionTitle"}, first: {from: "first"},
        clearable: {from: "clearable"}, isMessage: {from: "isMessage"}, generic: {from: "generic"},
        removable: {from: "removable"}, row: {from: "row"}, title: {from: "title"}, image: {from: "image"},
      }},
  },
};

export default (
  <Screen title={{key: "Common.Search"}} tableStyle="plain" fidelity="plain_rows"
    rightItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancel, bold: false}}>
    <SearchBar placeholder={dto.placeholder} onChangeText={delegate.searchTextChanged} status={dto.status} />
    <Segmented placement="bar" background="scope" inset={6} touch="down" style="scopePlates" divided={true}
      items={dto.segments} selected={dto.selected} onChange={delegate.selectScope} />
    <Section when={dto.filterVisible}>
      <Bar height={dto.filterHeight}>
        <Chips items={dto.chatTitles} selected={dto.chatType} onChange={delegate.selectChatType} when={dto.chatTypesVisible} />
        <Chips items={dto.tags} onChange={delegate.selectTag} when={dto.hasTags} />
        <Button title={dto.scopeTitle} selected={dto.scoped} onPress={delegate.leaveScope} when={dto.scoped} />
        <Button title={dto.senderTitle} selected={dto.senderSelected} onPress={delegate.senderTapped}
          sheet={{title: dto.sheetTitle, options: dto.senderOptions, onSelect: delegate.applySender}} when={dto.showSender} />
      </Bar>
    </Section>
    <SectionList data={dto.rows} keyExtractor="rowId" sectionExtractor="sectionTitle"
      hasMore={dto.hasMore} onLoadMore={delegate.loadMore}
      headerSlot={{type: "TGSearchCategoryHeaderData", factory: "dataWithTitle:first:clearable:", args: [item.sectionTitle, item.first, item.clearable], height: 25}}>
      <Component when={item.isMessage} data={{type: "TGSearchResultItem", factory: "dataWithItem:", args: [item.row]}} height={73} onPress={{select: true}} onLongPress={{longPress: true}} />
      <Component when={item.generic} data={{type: "TGSearchResultItem", factory: "dataWithItem:", args: [item.row]}} height={51} onPress={{select: true}} onLongPress={{longPress: true}} removeTitle={{key: "Appearance.RemoveTheme"}} removable={item.removable} onRemove={{remove: true}} />
    </SectionList>
  </Screen>
);
