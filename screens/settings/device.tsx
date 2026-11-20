import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    modelName: "text",
    machine: "text",
    chipAndMemory: "text",
    screenText: "text",
    systemVersion: "text",
    freeSpaceText: "text",
    tierName: "text",
    featuresFooter: "text",
    capabilities: {list: "item"},
  },
  item: {
    identifier: "text",
    title: "text",
    detail: "text",
  },
  list: {items: "capabilities", model: "NSDictionary", access: "dictionary", imports: ["TGDeviceFields.h"],
    fields: {identifier: {from: "identifier", via: "TGDeviceIdentifier"}, title: {from: "title", via: "TGDeviceTitle"}, detail: {from: "detail", via: "TGDeviceDetail"}}},
  load: {bridge: "loadWithCompletion"},
  derived: {
    modelName: {bridge: "modelName", args: []},
    machine: {bridge: "machine", args: []},
    chipAndMemory: {bridge: "chipAndMemory", args: []},
    screenText: {bridge: "screenText", args: []},
    systemVersion: {bridge: "systemVersion", args: []},
    freeSpaceText: {bridge: "freeSpaceText", args: []},
    tierName: {bridge: "tierName", args: []},
    featuresFooter: {bridge: "featuresFooter", args: []},
  },
};

export default (
  <Screen title={{key: "AuthSessions.View.Device"}} copied={{key: "Device.Copied"}} tableStyle="grouped" fidelity="device_info">
    <Section id="hardware" header={{key: "Device.Hardware"}} footer={{key: "Device.HardwareFooter"}}>
      <Cell id="model" title={{key: "Device.Model"}} detail={dto.modelName} copy />
      <Cell id="identifier" title={{key: "Device.Identifier"}} detail={dto.machine} copy />
      <Cell id="chip" title={{key: "Device.ChipAndMemory"}} detail={dto.chipAndMemory} copy />
      <Cell id="screen" title={{key: "Device.Screen"}} detail={dto.screenText} copy />
      <Cell id="system" title={{key: "AuthSessions.View.OS"}} detail={dto.systemVersion} copy />
      <Cell id="free" title={{key: "Device.FreeSpace"}} detail={dto.freeSpaceText} copy />
      <Cell id="tier" title={{key: "Device.Tier"}} detail={dto.tierName} copy />
    </Section>
    <Section id="features" header={{key: "Device.Features"}} footer={dto.featuresFooter}>
      <FlatList data={dto.capabilities} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
  </Screen>
);