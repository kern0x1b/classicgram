import type { ScreenContract } from "uigen";
import { Screen, SectionList, SearchBar, Segmented, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    screenTitle: "text", doneTitle: "text", canFinish: "bool", allowsMultiplePicks: "bool",
    rows: {list: "item"}, modeTitles: "texts", modeIndex: "int", sectionIndexTitles: "texts",
  },
  item: {
    identifier: "text", sectionKey: "text", sectionTitle: "text", sectionFirst: "bool",
    rowData: "object", height: "int", isEmpty: "bool", isChat: "bool",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    doneTitle: {bridge: "doneTitle", args: []},
    canFinish: {bridge: "canFinish", args: []},
    allowsMultiplePicks: {bridge: "allowsMultiplePicks", args: []},
    modeTitles: {bridge: "modeTitles", args: []},
    modeIndex: {bridge: "modeIndex", args: []},
    sectionIndexTitles: {bridge: "sectionIndexTitles", args: []},
  },
  list: {items: "rows", model: "TGForwardPickerRow", access: "object", imports: ["TGForwardPickerRow.h"],
    fields: {
      identifier: {from: "identifier"}, sectionKey: {from: "sectionKey"}, sectionTitle: {from: "sectionTitle"},
      sectionFirst: {from: "sectionFirst"}, rowData: {from: "rowData"}, height: {from: "height"},
      isEmpty: {from: "isEmpty"}, isChat: {from: "isChat"},
    }},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="plain_rows" indexTitles={dto.sectionIndexTitles}
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPressed}}
    rightItem={{title: dto.doneTitle, onPress: delegate.donePressed, enabled: dto.canFinish, visible: dto.allowsMultiplePicks}}>
    <SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.searchChanged} />
    <Segmented placement="bar" edge="bottom" background="plate" inset={10} touch="down" style="buttonGroup"
      items={dto.modeTitles} selected={dto.modeIndex} onChange={delegate.selectMode} />
    <SectionList data={dto.rows} keyExtractor="identifier" sectionExtractor="sectionKey"
      headerSlot={{type: "TGTableCategoryHeaderData", factory: "dataWithTitle:first:quiet:", args: [item.sectionTitle, item.sectionFirst, false], height: 25}}>
      <Component when={item.isEmpty}
        data={{type: "TGTableMessageRowData", factory: "dataWithRow:", args: [item.rowData]}} height={item.height} />
      <Component when={item.isChat}
        data={{type: "TGTableChatRowData", factory: "dataWithRow:", args: [item.rowData]}} height={item.height}
        onPress={{select: true}} />
    </SectionList>
  </Screen>
);
