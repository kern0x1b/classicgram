import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {days: {list: "item"}, timeZoneId: "text", footerText: "text", editable: "bool", readOnly: "bool", saveEnabled: "bool", formFailed: "bool"},
  item: {
    identifier: "text", isDay: "bool", isField: "bool", isPicker: "bool", interactive: "bool", plainDay: "bool",
    title: "text", detail: "text", open: "bool", dayIndex: "int", field: "int", minute: "int",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    timeZoneId: {bridge: "timeZoneId", args: []},
    footerText: {bridge: "footerText", args: []},
    editable: {bridge: "editable", args: []},
    readOnly: {bridge: "readOnly", args: []},
    saveEnabled: {bridge: "saveEnabled", args: []},
    formFailed: {bridge: "formFailed", args: []},
  },
  list: {items: "days", model: "TGBusinessHoursRowModel", access: "object", imports: ["TGBusinessHoursRowModel.h"],
    fields: {
      identifier: {from: "identifier"}, isDay: {from: "isDay"}, isField: {from: "isField"}, isPicker: {from: "isPicker"},
      interactive: {from: "interactive"}, plainDay: {from: "plainDay"}, title: {from: "title"}, detail: {from: "detail"},
      open: {from: "open"}, dayIndex: {from: "dayIndex"}, field: {from: "field"}, minute: {from: "minute"},
    }},
};

export default (
  <Screen title={{key: "Business.OpeningHours"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Save"}, onPress: delegate.save, enabled: dto.saveEnabled}}>
    <Section>
      <Cell when={dto.editable} title={{key: "BusinessHoursSetup.TimeZone"}} detail={dto.timeZoneId} accessory="disclosure" onPress={delegate.openTimeZonePicker} />
      <Cell when={dto.readOnly} title={{key: "BusinessHoursSetup.TimeZone"}} detail={dto.timeZoneId} />
    </Section>
    <Section footer={dto.footerText} footerNegative={dto.formFailed}>
      <FlatList data={dto.days} keyExtractor="identifier">
        <Cell when={item.interactive} title={item.title} detail={item.detail} accessory="switch" value={item.open} enabled={dto.editable} onValueChange={{toggle: true}} onPress={{select: true}} />
        <Cell when={item.plainDay} title={item.title} detail={item.detail} accessory="switch" value={item.open} enabled={dto.editable} onValueChange={{toggle: true}} />
        <Cell when={item.isField} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Component when={item.isPicker} data={{type: "TGTableTimePickerData", factory: "dataWithMinute:changed:", args: [item.minute]}} height={216} onChange={{change: true}} />
      </FlatList>
    </Section>
  </Screen>
);
