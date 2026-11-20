import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {backgroundRows: {list: "item"}, messageRows: {list: "item"}, chatRows: {list: "item"}},
  item: {rowId: "int64", title: "text", detail: "text", value: "bool", isDisclosure: "bool", isSwitch: "bool"},
  load: {bridge: "loadWithCompletion"},
  lists: {
    backgroundRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAppearanceRowFields.h"],
      fields: {rowId: {position: true}, title: {from: "self", via: "TGAppearanceRowTitle"}, detail: {from: "self", via: "TGAppearanceRowDetail"},
        value: {from: "self", via: "TGAppearanceRowValue"}, isDisclosure: {from: "self", via: "TGAppearanceRowIsDisclosure"},
        isSwitch: {from: "self", via: "TGAppearanceRowIsSwitch"}}},
    messageRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAppearanceRowFields.h"],
      fields: {rowId: {position: true}, title: {from: "self", via: "TGAppearanceRowTitle"}, detail: {from: "self", via: "TGAppearanceRowDetail"},
        value: {from: "self", via: "TGAppearanceRowValue"}, isDisclosure: {from: "self", via: "TGAppearanceRowIsDisclosure"},
        isSwitch: {from: "self", via: "TGAppearanceRowIsSwitch"}}},
    chatRows: {model: "NSDictionary", access: "dictionary", imports: ["TGAppearanceRowFields.h"],
      fields: {rowId: {position: true}, title: {from: "self", via: "TGAppearanceRowTitle"}, detail: {from: "self", via: "TGAppearanceRowDetail"},
        value: {from: "self", via: "TGAppearanceRowValue"}, isDisclosure: {from: "self", via: "TGAppearanceRowIsDisclosure"},
        isSwitch: {from: "self", via: "TGAppearanceRowIsSwitch"}}},
  },
};

export default (
  <Screen title={{key: "Settings.Appearance"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.backgroundRows} keyExtractor="rowId">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Appearance.MessageSection"}} footer={{key: "Appearance.TextSizeFooter"}}>
      <FlatList data={dto.messageRows} keyExtractor="rowId">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "DialogList.Title"}} footer={{key: "Appearance.ChatsSectionFooter"}}>
      <FlatList data={dto.chatRows} keyExtractor="rowId">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} titleStyle="bold17" detailStyle="system" detailLines={1} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
  </Screen>
);
