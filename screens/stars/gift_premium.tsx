import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {canSend: "bool", hasOptions: "bool", isLoading: "bool", messageText: "text", tiers: {list: "item"}, tierHeader: "text"},
  item: {detail: "text", rowId: "int", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    canSend: {bridge: "canSend", args: []},
    hasOptions: {bridge: "hasOptions", args: []},
    isLoading: {bridge: "isLoading", args: []},
    messageText: {bridge: "messageText", args: []},
    tierHeader: {bridge: "tierHeader", args: []},
  },
  list: {items: "tiers", model: "TDPremiumGiftPaymentOption", access: "object", imports: ["TDPremiumGiftPaymentOption.h", "TGGiftPremiumFields.h"],
    fields: {detail: {from: "self", via: "TGGiftPremiumDetail"}, rowId: {position: true}, title: {from: "self", via: "TGGiftPremiumTitle"}}},
};

export default (
  <Screen title={{key: "Premium.Gift.ContactSelection.Title"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "MediaPicker.Send"}, onPress: delegate.send, enabled: dto.canSend}}>
    <Section header={dto.tierHeader}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, empty: {key: "Premium.GiftOptionsUnavailable"}}}>
      <FlatList data={dto.tiers} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.hasOptions} header={{key: "Gift.Send.Customize.MessagePlaceholder"}}>
      <TextInput value={dto.messageText} onChangeText={delegate.setMessageText}
        placeholder={{key: "Gift.Send.Customize.MessageFieldPlaceholder"}} returns="done" fill />
    </Section>
  </Screen>
);
