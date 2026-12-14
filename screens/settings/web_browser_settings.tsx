import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {inAppRows: {list: "item"}, externalRows: {list: "item"}, opensLinksExternally: "bool",
    inAppHeader: "text", inAppFooter: "text", externalHeader: "text", hasExceptions: "bool"},
  item: {rowId: "int64", title: "text", detail: "text", url: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {opensLinksExternally: {bridge: "opensLinksExternally", args: []},
    inAppHeader: {bridge: "inAppHeader", args: []}, inAppFooter: {bridge: "inAppFooter", args: []},
    externalHeader: {bridge: "externalHeader", args: []}, hasExceptions: {bridge: "hasExceptions", args: []}},
  lists: {
    inAppRows: {model: "TDWebDomainException", access: "object",
      imports: ["TDWebDomainException.h", "TDWebBrowserSettings.h", "TGWebBrowserSettingsFields.h", "TGWebBrowserExceptionRows.h"],
      fields: {rowId: {position: true}, title: {from: "domain"}, detail: {from: "self", via: "TGWebBrowserExceptionDetail"},
        url: {from: "self", via: "TGWebBrowserExceptionRemovalURL"}}},
    externalRows: {model: "TDWebDomainException", access: "object",
      imports: ["TDWebDomainException.h", "TDWebBrowserSettings.h", "TGWebBrowserSettingsFields.h", "TGWebBrowserExceptionRows.h"],
      fields: {rowId: {position: true}, title: {from: "domain"}, detail: {from: "self", via: "TGWebBrowserExceptionDetail"},
        url: {from: "self", via: "TGWebBrowserExceptionRemovalURL"}}},
  },
};

export default (
  <Screen title={{key: "WebBrowser.Title"}} tableStyle="grouped" fidelity="settings_leading">
    <Section footer={{key: "WebBrowser.OpenLinksInfo"}}>
      <Cell title={{key: "WebBrowser.OpenLinksIn.Title"}} accessory="switch" value={dto.opensLinksExternally}
        onValueChange={{request: {call: delegate.setOpensLinksExternally, onSuccess: [], onFailure: ["reload", "alert"],
          alert: {key: "Privacy.TheSettingCouldNotBeChanged"}}}} />
    </Section>
    <Section header={dto.inAppHeader} footer={dto.inAppFooter}>
      <FlatList data={dto.inAppRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section header={dto.externalHeader}>
      <FlatList data={dto.externalRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section>
      <Cell id="add_exception" title={{key: "WebBrowser.Exceptions.AddException"}} accessory="link" tone="info" onPress={delegate.addException} />
      <Cell when={dto.hasExceptions} title={{key: "WebBrowser.Exceptions.DeleteAll"}} destructive onPress={delegate.deleteAllExceptions} />
    </Section>
  </Screen>
);
