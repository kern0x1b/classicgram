import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {networks: {list: "item"}, useLessDataForCalls: "bool"},
  item: {network: "text", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {useLessDataForCalls: {bridge: "useLessDataForCalls", args: []}},
  list: {items: "networks", model: "NSString", access: "object", imports: ["TGAutoDownloadFields.h"],
    fields: {network: {from: "self", via: "TGAutoDownloadNetworkKind"}, title: {from: "self", via: "TGAutoDownloadNetworkTitle"},
      detail: {from: "self", via: "TGAutoDownloadNetworkDetail"}}},
};

export default (
  <Screen title={{key: "ChatSettings.AutoDownloadEnabled"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "AutoDownloadSettings.DownloadAutomaticallyOn"}} footer={{key: "AutoDownloadSettings.NetworkStateFooter"}}>
      <FlatList data={dto.networks} keyExtractor="network">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" titleStyle="bold17" detailStyle="system" detailLines={1} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Calls.TabTitle"}} footer={{key: "AutoDownloadSettings.CallsNetworkFooter"}}>
      <Cell title={{key: "ChatSettings.UseLessDataForCalls"}} accessory="switch" value={dto.useLessDataForCalls} onValueChange={delegate.setUseLessDataForCalls} />
    </Section>
  </Screen>
);
