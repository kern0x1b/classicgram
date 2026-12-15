import type { ScreenContract } from "uigen";
import { Screen, SearchBar, Section, FlatList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    pageTitle: "text", isGridPage: "bool", searchVisible: "bool",
    shareTitle: "text", shareVisible: "bool",
    addTitle: "text", addVisible: "bool", toggleEnabled: "bool",
    removeTitle: "text", removeVisible: "bool",
    editStickersTitle: "text", editStickersVisible: "bool",
    editTitle: "text", editBold: "bool", editVisible: "bool",
    bottomTitle: "text", bottomEnabled: "bool", bottomVisible: "bool", bottomDestructive: "bool", bottomPositive: "bool",
    showsSettings: "bool", showsPages: "bool", showsSearchSets: "bool", showsSets: "bool", showsRecent: "bool",
    showsSubpages: "bool", showsTwoSectionSets: "bool", showsArchive: "bool", showsTrending: "bool", showsGrid: "bool",
    setsHeader: "text", setsFooter: "text", setsSearchFooter: "text", twoSectionFooter: "text",
    archiveFooter: "text", trendFooter: "text",
    archiveLoading: "bool", trendLoading: "bool", gridLoading: "bool",
    archiveHasMore: "bool", trendHasMore: "bool",
    settingsRows: {list: "item"}, pageRows: {list: "item"}, setRows: {list: "item"}, searchSetRows: {list: "item"},
    subpageRows: {list: "item"}, archiveRows: {list: "item"}, trendRows: {list: "item"}, tileRows: {list: "item"},
  },
  item: {identifier: "text", title: "text", detail: "text", value: "bool", isSwitch: "bool", isDisclosure: "bool", data: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    pageTitle: {bridge: "pageTitle", args: []}, isGridPage: {bridge: "isGridPage", args: []}, searchVisible: {bridge: "searchVisible", args: []},
    shareTitle: {bridge: "shareTitle", args: []}, shareVisible: {bridge: "shareVisible", args: []},
    addTitle: {bridge: "addTitle", args: []}, addVisible: {bridge: "addVisible", args: []}, toggleEnabled: {bridge: "toggleEnabled", args: []},
    removeTitle: {bridge: "removeTitle", args: []}, removeVisible: {bridge: "removeVisible", args: []},
    editStickersTitle: {bridge: "editStickersTitle", args: []}, editStickersVisible: {bridge: "editStickersVisible", args: []},
    editTitle: {bridge: "editTitle", args: []}, editBold: {bridge: "editBold", args: []}, editVisible: {bridge: "editVisible", args: []},
    bottomTitle: {bridge: "bottomTitle", args: []}, bottomEnabled: {bridge: "bottomEnabled", args: []}, bottomVisible: {bridge: "bottomVisible", args: []},
    bottomDestructive: {bridge: "bottomDestructive", args: []}, bottomPositive: {bridge: "bottomPositive", args: []},
    showsSettings: {bridge: "showsSettings", args: []}, showsPages: {bridge: "showsPages", args: []},
    showsSearchSets: {bridge: "showsSearchSets", args: []}, showsSets: {bridge: "showsSets", args: []},
    showsRecent: {bridge: "showsRecent", args: []}, showsSubpages: {bridge: "showsSubpages", args: []},
    showsTwoSectionSets: {bridge: "showsTwoSectionSets", args: []}, showsArchive: {bridge: "showsArchive", args: []},
    showsTrending: {bridge: "showsTrending", args: []}, showsGrid: {bridge: "showsGrid", args: []},
    setsHeader: {bridge: "setsHeader", args: []}, setsFooter: {bridge: "setsFooter", args: []},
    setsSearchFooter: {bridge: "setsSearchFooter", args: []}, twoSectionFooter: {bridge: "twoSectionFooter", args: []},
    archiveFooter: {bridge: "archiveFooter", args: []}, trendFooter: {bridge: "trendFooter", args: []},
    archiveLoading: {bridge: "archiveLoading", args: []},
    trendLoading: {bridge: "trendLoading", args: []}, gridLoading: {bridge: "gridLoading", args: []},
    archiveHasMore: {bridge: "archiveHasMore", args: []}, trendHasMore: {bridge: "trendHasMore", args: []},
  },
  lists: {
    settingsRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
    pageRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
    setRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
    searchSetRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
    subpageRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
    archiveRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
    trendRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
    tileRows: {model: "TGStickersRow", access: "object", imports: ["TGStickersRow.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"}, isSwitch: {from: "isSwitch"}, isDisclosure: {from: "isDisclosure"}, data: {from: "data"}}},
  },
};

export default (
  <Screen title={dto.pageTitle} tableStyle="grouped" plainWhen={dto.isGridPage} onEditingEnd={delegate.editingEnded} fidelity="settings_grouped_lines"
    rightItems={[
      {title: dto.shareTitle, onPress: delegate.sharePressed, visible: dto.shareVisible, bold: false},
      {title: dto.addTitle, onPress: delegate.togglePressed, enabled: dto.toggleEnabled, visible: dto.addVisible, bold: true},
      {title: dto.removeTitle, onPress: delegate.togglePressed, enabled: dto.toggleEnabled, visible: dto.removeVisible, bold: false},
      {title: dto.editStickersTitle, onPress: delegate.editStickersPressed, visible: dto.editStickersVisible, bold: true},
      {title: dto.editTitle, onPress: delegate.editPressed, visible: dto.editVisible, bold: dto.editBold},
    ]}
    bottomButton={{title: dto.bottomTitle, onPress: delegate.bottomPressed, enabled: dto.bottomEnabled, visible: dto.bottomVisible,
      destructive: dto.bottomDestructive, positive: dto.bottomPositive}}>
    <SearchBar when={dto.searchVisible} placeholder={{key: "Stickers.Search"}} onChangeText={delegate.searchChanged} />
    <Section when={dto.showsSettings} id="settings">
      <FlatList data={dto.settingsRows} keyExtractor="identifier">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsPages} id="pages">
      <FlatList data={dto.pageRows} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsSearchSets} id="searchSets" header={dto.setsHeader} footer={dto.setsSearchFooter}>
      <FlatList data={dto.searchSetRows} keyExtractor="identifier">
        <Component data={{type: "TGTableStickerSetRowData", factory: "dataWithSlot:", args: [item.data]}} height={51} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsSets} id="sets" header={dto.setsHeader} footer={dto.setsFooter}
      onReorder={delegate.moveSet} onRemove={delegate.removeSet} removeTitle={{key: "Appearance.RemoveTheme"}}>
      <FlatList data={dto.setRows} keyExtractor="identifier">
        <Component data={{type: "TGTableStickerSetRowData", factory: "dataWithSlot:", args: [item.data]}} height={51} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsRecent} id="recent">
      <Cell id="recent.clear_recent" title={{key: "Stickers.ClearRecent"}} destructive onPress={delegate.clearRecentRows} />
      <Cell id="recent.clear_reactions" title={{key: "Stickers.ClearRecentReactions"}} destructive onPress={delegate.clearRecentReactionsRows} />
    </Section>
    <Section when={dto.showsSubpages} id="subpages">
      <FlatList data={dto.subpageRows} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsTwoSectionSets} id="twoSectionSets" footer={dto.twoSectionFooter}
      onReorder={delegate.moveSet} onRemove={delegate.removeSet} removeTitle={{key: "Appearance.RemoveTheme"}}>
      <FlatList data={dto.setRows} keyExtractor="identifier">
        <Component data={{type: "TGTableStickerSetRowData", factory: "dataWithSlot:", args: [item.data]}} height={51} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsArchive} id="archive" footer={dto.archiveFooter}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.archiveLoading}}
      hasMore={dto.archiveHasMore} onLoadMore={delegate.loadMoreArchive}
      onRemove={delegate.removeSet} removeTitle={{key: "Appearance.RemoveTheme"}}>
      <FlatList data={dto.archiveRows} keyExtractor="identifier">
        <Component data={{type: "TGTableStickerSetRowData", factory: "dataWithSlot:", args: [item.data]}} height={51} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsTrending} id="trending" footer={dto.trendFooter}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.trendLoading}}
      hasMore={dto.trendHasMore} onLoadMore={delegate.loadMoreTrending}>
      <FlatList data={dto.trendRows} keyExtractor="identifier">
        <Component data={{type: "TGTableStickerTrendRowData", factory: "dataWithSlot:", args: [item.data]}} height={78} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsGrid} id="stickers"
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.gridLoading}}>
      <FlatList data={dto.tileRows} keyExtractor="identifier">
        <Component data={{type: "TGTableStickerTilesRowData", factory: "dataWithSlot:", args: [item.data]}} height={78} />
      </FlatList>
    </Section>
  </Screen>
);
