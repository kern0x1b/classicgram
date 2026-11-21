import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {hasPasteboardLink: "bool", proxiesFooter: "text", proxyRows: {list: "item"}, statusDetail: "text", statusText: "text"},
  item: {identifier: "text", title: "text", subtitle: "text", checked: "bool", removable: "bool", isDirect: "bool", isProxy: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    hasPasteboardLink: {bridge: "hasPasteboardLink", args: []},
    proxiesFooter: {bridge: "proxiesFooter", args: []},
    statusDetail: {bridge: "statusDetail", args: []},
    statusText: {bridge: "statusText", args: []},
  },
  list: {items: "proxyRows", model: "NSDictionary", access: "dictionary", imports: ["TGProxyFields.h"],
    fields: {
      identifier: {from: "identifier", via: "TGProxyIdentifier"},
      title: {from: "title", via: "TGProxyTitle"},
      subtitle: {from: "subtitle", via: "TGProxySubtitle"},
      checked: {from: "checked", via: "TGProxyChecked"},
      removable: {from: "removable", via: "TGProxyRemovable"},
      isDirect: {from: "isDirect", via: "TGProxyIsDirect"},
      isProxy: {from: "isProxy", via: "TGProxyIsProxy"},
    }},
};

export default (
  <Screen title={{key: "SocksProxySetup.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "SocksProxySetup.Connection"}}>
      <Cell title={dto.statusText} subtitle={dto.statusDetail} />
    </Section>
    <Section header={{key: "SocksProxySetup.SavedProxies"}} footer={dto.proxiesFooter}>
      <FlatList data={dto.proxyRows} keyExtractor="identifier">
        <Cell when={item.isDirect} title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.checked} onPress={{select: true}} />
        <Cell when={item.isProxy} title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.checked} onPress={{select: true}}
          onLongPress={{longPress: true}} removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} removable={item.removable} />
      </FlatList>
    </Section>
    <Section>
      <Cell title={{key: "SocksProxySetup.AddProxy"}} onPress={delegate.addTapped} />
      <Cell title={{key: "SocksProxySetup.ScanProxyQRCode"}} onPress={delegate.scanTapped} />
      <Cell when={dto.hasPasteboardLink} title={{key: "SocksProxySetup.AddProxyFromLink"}} onPress={delegate.pasteTapped} />
    </Section>
  </Screen>
);
