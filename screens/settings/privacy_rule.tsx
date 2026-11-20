import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {values: {list: "item"}, exceptions: {list: "item"}, screenTitle: "text", valueFooter: "text", showsExceptions: "bool"},
  item: {identifier: "text", title: "text", detail: "text", value: "bool", isCheck: "bool", isDisclosure: "bool", isSwitch: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, valueFooter: {bridge: "valueFooter", args: []}, showsExceptions: {bridge: "showsExceptions", args: []}},
  lists: {
    values: {model: "TGPrivacyRuleRowModel", access: "object", imports: ["TGPrivacyRuleRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"},
        isCheck: {from: "isCheck"}, isDisclosure: {from: "isDisclosure"}, isSwitch: {from: "isSwitch"}}},
    exceptions: {model: "TGPrivacyRuleRowModel", access: "object", imports: ["TGPrivacyRuleRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, value: {from: "value"},
        isCheck: {from: "isCheck"}, isDisclosure: {from: "isDisclosure"}, isSwitch: {from: "isSwitch"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "Privacy.WhoCanSeeThis"}} footer={dto.valueFooter}>
      <FlatList data={dto.values} keyExtractor="identifier">
        <Cell when={item.isCheck} title={item.title} accessory="checkmark" value={item.selected} titleStyle="bold17" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Privacy.Exceptions"}} footer={{key: "Privacy.ExceptionsFooter"}} when={dto.showsExceptions}>
      <FlatList data={dto.exceptions} keyExtractor="identifier">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" titleStyle="bold17" onPress={{select: true}} />
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
  </Screen>
);
