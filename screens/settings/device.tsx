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
  <Screen title={{key: "AuthSessions.View.Device"}} tableStyle="grouped" fidelity="device_info">
    <Section header={{key: "Device.Hardware"}} footer={{key: "Device.HardwareFooter"}}>
      <Cell title={{key: "Device.Model"}} subtitle={dto.modelName} detailStyle="system" detailLines={1} />
      <Cell title={{key: "Device.Identifier"}} subtitle={dto.machine} detailStyle="system" detailLines={1} />
      <Cell title={{key: "Device.ChipAndMemory"}} subtitle={dto.chipAndMemory} detailStyle="system" detailLines={1} />
      <Cell title={{key: "Device.Screen"}} subtitle={dto.screenText} detailStyle="system" detailLines={1} />
      <Cell title={{key: "AuthSessions.View.OS"}} subtitle={dto.systemVersion} detailStyle="system" detailLines={1} />
      <Cell title={{key: "Device.FreeSpace"}} subtitle={dto.freeSpaceText} detailStyle="system" detailLines={1} />
      <Cell title={{key: "Device.Tier"}} subtitle={dto.tierName} detailStyle="system" detailLines={1} />
    </Section>
    <Section header={{key: "Device.Features"}} footer={dto.featuresFooter}>
      <FlatList data={dto.capabilities} keyExtractor="identifier">
        <Cell title={item.title} subtitle={item.detail} detailStyle="system" detailLines={1} />
      </FlatList>
    </Section>
  </Screen>
);