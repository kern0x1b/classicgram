import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {mediaRows: {list: "item"}, loadingRows: {list: "item"}, screenTitle: "text", autoDownloadEnabled: "bool"},
  item: {rowId: "int", title: "text", detail: "text", value: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, autoDownloadEnabled: {bridge: "autoDownloadEnabled", args: []}},
  lists: {
    mediaRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAutoDownloadKindFields.h"],
      fields: {rowId: {position: true}, title: {from: "title", via: "TGAutoDownloadKindTitle"},
        detail: {from: "detail", via: "TGAutoDownloadKindDetail"}, value: {from: "value", via: "TGAutoDownloadKindValue"}}},
    loadingRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAutoDownloadKindFields.h"],
      fields: {rowId: {position: true}, title: {from: "title", via: "TGAutoDownloadKindTitle"},
        detail: {from: "detail", via: "TGAutoDownloadKindDetail"}, value: {from: "value", via: "TGAutoDownloadKindValue"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "AutoDownloadSettings.OffFooter"}}>
      <Cell title={{key: "ChatSettings.AutoDownloadEnabled"}} accessory="switch" value={dto.autoDownloadEnabled} onValueChange={delegate.setAutoDownloadEnabled} />
    </Section>
    <Section header={{key: "AutoDownloadSettings.MediaTypes"}} footer={{key: "AutoDownloadSettings.MediaTypesFooter"}}>
      <FlatList data={dto.mediaRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1}
          accessory="disclosure" enabled={dto.autoDownloadEnabled} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "AutoDownloadSettings.WhileLoading"}} footer={{key: "AutoDownloadSettings.WhileLoadingFooter"}}>
      <FlatList data={dto.loadingRows} keyExtractor="rowId">
        <Cell title={item.title} titleStyle="bold17" accessory="switch" value={item.value} enabled={dto.autoDownloadEnabled} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section footer={{key: "AutoDownloadSettings.PresetFooter"}}>
      <Cell title={{key: "Settings.UseAPreset"}} accessory="disclosure" onPress={delegate.choosePreset} />
    </Section>
  </Screen>
);
