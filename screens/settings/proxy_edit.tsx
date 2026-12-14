import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {screenTitle: "text", canSave: "bool", fieldsFooter: "text", fieldsFailed: "bool", showsPasteRow: "bool", type: {list: "item"}, fields: {list: "item"}},
  item: {identifier: "text", title: "text", detail: "text", checked: "bool", value: "text", placeholder: "text", numeric: "bool", secure: "bool", focused: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, canSave: {bridge: "canSave", args: []},
    fieldsFooter: {bridge: "fieldsFooter", args: []}, fieldsFailed: {bridge: "fieldsFailed", args: []}, showsPasteRow: {bridge: "showsPasteRow", args: []}},
  lists: {
    type: {model: "NSDictionary", access: "dictionary", imports: ["TGProxyEditFields.h"],
      fields: {identifier: {from: "self", via: "TGProxyEditIdentifier"}, title: {from: "self", via: "TGProxyEditTitle"},
        detail: {from: "self", via: "TGProxyEditDetail"}, checked: {from: "self", via: "TGProxyEditChecked"},
        value: {from: "self", via: "TGProxyEditValue"}, placeholder: {from: "self", via: "TGProxyEditPlaceholder"},
        numeric: {from: "self", via: "TGProxyEditNumeric"}, secure: {from: "self", via: "TGProxyEditSecure"},
        focused: {from: "self", via: "TGProxyEditFocused"}}},
    fields: {model: "NSDictionary", access: "dictionary", imports: ["TGProxyEditFields.h"],
      fields: {identifier: {from: "self", via: "TGProxyEditIdentifier"}, title: {from: "self", via: "TGProxyEditTitle"},
        detail: {from: "self", via: "TGProxyEditDetail"}, checked: {from: "self", via: "TGProxyEditChecked"},
        value: {from: "self", via: "TGProxyEditValue"}, placeholder: {from: "self", via: "TGProxyEditPlaceholder"},
        numeric: {from: "self", via: "TGProxyEditNumeric"}, secure: {from: "self", via: "TGProxyEditSecure"},
        focused: {from: "self", via: "TGProxyEditFocused"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.save, enabled: dto.canSave, bold: true}}>
    <Section header={{key: "SocksProxySetup.ProxyType"}}>
      <FlatList data={dto.type} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} accessory="checkmark" value={item.checked} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "SocksProxySetup.Connection"}} footer={dto.fieldsFooter} footerNegative={dto.fieldsFailed}>
      <FlatList data={dto.fields} keyExtractor="identifier">
        <TextInput value={item.value} placeholder={item.placeholder} numeric={item.numeric} secure={item.secure}
          exact focus={item.focused} onChangeText={{change: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsPasteRow} footer={{key: "SocksProxySetup.PasteLinkFooter"}}>
      <Cell id="paste" title={{key: "SocksProxySetup.PasteFromClipboard"}} onPress={delegate.pasteLink} />
    </Section>
  </Screen>
);
