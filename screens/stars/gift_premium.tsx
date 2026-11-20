import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {
    tiers: {list: "item"},
    tierHeader: "text",
    isLoading: "bool",
    hasOptions: "bool",
    canSend: "bool",
    messageText: "text",
  },
  item: {
    identifier: "text",
    title: "text",
    detail: "text",
    isSelected: "bool",
  },
  list: {items: "tiers", model: "NSDictionary", access: "dictionary", imports: ["TGGiftPremiumFields.h"],
    fields: {identifier: {from: "identifier", via: "TGGiftPremiumIdentifier"}, title: {from: "title", via: "TGGiftPremiumTitle"}, detail: {from: "detail", via: "TGGiftPremiumDetail"}, isSelected: {from: "isSelected", via: "TGGiftPremiumIsSelected"}}},
  load: {bridge: "loadWithCompletion"},
  derived: {
    tierHeader: {bridge: "tierHeader", args: []},
    isLoading: {bridge: "isLoading", args: []},
    hasOptions: {bridge: "hasOptions", args: []},
    canSend: {bridge: "canSend", args: []},
    messageText: {bridge: "messageText", args: []},
  },
};

export default (
  <Screen title={{key: "Premium.Gift.ContactSelection.Title"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "MediaPicker.Send"}, onPress: delegate.send}}>
    <Section header={dto.tierHeader}
      status={{loading: {key: "Common.Loading"}}}>
      <FlatList data={dto.tiers} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} accessory="checkmark" value={item.isSelected} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.hasOptions} header={{key: "Gift.Send.Customize.MessagePlaceholder"}}>
    </Section>
  </Screen>
);