import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {dataSaver: "bool", topChatsLoaded: "bool", privacyRows: {list: "item"}, archiveRows: {list: "item"}},
  item: {identifier: "text", title: "text", on: "bool", isSwitch: "bool", isTopPeers: "bool", isReset: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {dataSaver: {bridge: "dataSaver", args: []}, topChatsLoaded: {bridge: "topChatsLoaded", args: []}},
  lists: {
    privacyRows: {model: "TGDataRowModel", access: "object", imports: ["TGDataRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, on: {from: "on"}, isSwitch: {from: "isSwitch"}, isTopPeers: {from: "isTopPeers"}, isReset: {from: "isReset"}}},
    archiveRows: {model: "TGDataRowModel", access: "object", imports: ["TGDataRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, on: {from: "on"}, isSwitch: {from: "isSwitch"}, isTopPeers: {from: "isTopPeers"}, isReset: {from: "isReset"}}},
  },
};

export default (
  <Screen title={{key: "Settings.ChatSettings"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section id="main" footer={{key: "Settings.DataSaverFooter"}}>
      <Cell id="cache" title={{key: "ChatSettings.Cache"}} accessory="disclosure" onPress={delegate.openCache} />
      <Cell id="data_usage" title={{key: "DataUsage.Header"}} accessory="disclosure" onPress={delegate.openDataUsage} />
      <Cell id="auto_download" title={{key: "ChatSettings.AutoDownloadEnabled"}} accessory="disclosure" onPress={delegate.openAutoDownload} />
      <Cell id="autosave" title={{key: "Preview.SaveToCameraRoll"}} accessory="disclosure" onPress={delegate.openAutosave} />
      <Cell id="device" title={{key: "Settings.DeviceInformation"}} accessory="disclosure" onPress={delegate.openDevice} />
      <Cell id="web_browser" title={{key: "WebBrowser.Title"}} accessory="disclosure" onPress={delegate.openWebBrowser} />
      <Cell id="data_saver" title={{key: "Settings.DataSaver"}} accessory="switch" value={dto.dataSaver} onValueChange={delegate.setDataSaver} />
    </Section>
    <Section id="privacy" header={{key: "ChatSettings.ContactsAndLinksSection"}} footer={{key: "ChatSettings.SyncContactsSectionFooter"}}>
      <FlatList data={dto.privacyRows} keyExtractor="identifier">
        <Cell when={item.isTopPeers} title={item.title} titleStyle="bold17" accessory="switch" value={item.on} enabled={dto.topChatsLoaded} onValueChange={{toggle: true}} />
        <Cell when={item.isSwitch} title={item.title} titleStyle="bold17" accessory="switch" value={item.on} onValueChange={{toggle: true}} />
        <Cell when={item.isReset} title={item.title} destructive onPress={{request: {call: delegate.deleteSyncedContacts, confirm: {message: {key: "Privacy.ContactsResetConfirmation"}, button: {key: "Privacy.ContactsReset"}}}}} />
      </FlatList>
    </Section>
    <Section id="archive" header={{key: "ChatList.Archive"}}>
      <FlatList data={dto.archiveRows} keyExtractor="identifier">
        <Cell title={item.title} titleStyle="bold17" accessory="switch" value={item.on} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section id="clear">
      <Cell id="clear_cache" title={{key: "Cache.ClearCache"}} destructive onPress={{request: {call: delegate.clearDatabase, resultTitle: {key: "Cache.Title"}, confirm: {title: {key: "Cache.ClearCache"}, message: {key: "ClearCache.Description"}, button: {key: "WebSearch_RecentSectionClear"}}}}} />
    </Section>
  </Screen>
);
