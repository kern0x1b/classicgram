import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {rights: {list: "item"}, screenTitle: "text", rankFooter: "text", showsRankSection: "bool", customTitle: "text",
    rightsHeader: "text", rightsFooter: "text", isLoading: "bool", showsFailure: "bool", isEditable: "bool",
    durationText: "text", durationFooter: "text", showsDurationSection: "bool",
    transferFooter: "text", showsTransferSection: "bool", showsDone: "bool", isSaveEnabled: "bool", isReadOnly: "bool"},
  item: {key: "text", title: "text", on: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    rankFooter: {bridge: "rankFooter", args: []},
    showsRankSection: {bridge: "showsRankSection", args: []},
    customTitle: {bridge: "customTitle", args: []},
    rightsHeader: {bridge: "rightsHeader", args: []},
    rightsFooter: {bridge: "rightsFooter", args: []},
    isLoading: {bridge: "isLoading", args: []},
    showsFailure: {bridge: "showsFailure", args: []},
    isEditable: {bridge: "isEditable", args: []},
    durationText: {bridge: "durationText", args: []},
    durationFooter: {bridge: "durationFooter", args: []},
    showsDurationSection: {bridge: "showsDurationSection", args: []},
    transferFooter: {bridge: "transferFooter", args: []},
    showsTransferSection: {bridge: "showsTransferSection", args: []},
    showsDone: {bridge: "showsDone", args: []},
    isSaveEnabled: {bridge: "isSaveEnabled", args: []},
    isReadOnly: {bridge: "isReadOnly", args: []},
  },
  list: {items: "rights", model: "NSDictionary", access: "dictionary", imports: ["TGMemberRightsFields.h"],
    fields: {key: {from: "key", via: "TGMemberRightsRowKey"}, title: {from: "title", via: "TGMemberRightsRowTitle"},
      on: {from: "on", via: "TGMemberRightsRowOn"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.save, enabled: dto.isSaveEnabled, visible: dto.showsDone}}>
    <Section id="rank" when={dto.showsRankSection} header={{key: "Group.EditAdmin.RankTitle"}} footer={dto.rankFooter}>
      <TextInput id="rank" value={dto.customTitle} placeholder={{key: "Stickers.SuggestNone"}}
        onChangeText={delegate.setCustomTitle} maxLength={16} disabled={dto.isReadOnly} fill exact />
    </Section>
    <Section id="rights" header={dto.rightsHeader} footer={dto.rightsFooter}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Login.UnknownError"}, failedWhen: dto.showsFailure}}>
      <FlatList data={dto.rights} keyExtractor="key">
        <Cell title={item.title} accessory="switch" value={item.on} enabled={dto.isEditable} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section id="duration" when={dto.showsDurationSection} header={{key: "GroupPermission.Duration"}} footer={dto.durationFooter}>
      <Cell id="duration" title={{key: "GroupPermission.Duration"}} detail={dto.durationText} accessory="disclosure" onPress={delegate.chooseDuration} />
    </Section>
    <Section id="transfer" when={dto.showsTransferSection} footer={dto.transferFooter}>
      <Cell id="transfer" title={{key: "Group.EditAdmin.TransferOwnership"}} destructive onPress={delegate.transferOwnership} />
    </Section>
  </Screen>
);
