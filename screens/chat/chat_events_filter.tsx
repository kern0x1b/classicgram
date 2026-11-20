import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {all: {list: "item"}, categories: {list: "item"}, admins: {list: "item"}, canDone: "bool", hasAdmins: "bool"},
  item: {rowId: "int", title: "text", detail: "text", value: "bool", isSwitch: "bool", isDisclosure: "bool", isCheck: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {canDone: {bridge: "canDone", args: []}, hasAdmins: {bridge: "hasAdmins", args: []}},
  lists: {
    all: {model: "NSDictionary", access: "dictionary", imports: ["TGChatEventsFilterFields.h"],
      fields: {rowId: {position: true}, title: {from: "self", via: "TGChatEventsFilterRowTitle"}, detail: {from: "self", via: "TGChatEventsFilterRowDetail"},
        value: {from: "self", via: "TGChatEventsFilterRowValue"}, isSwitch: {from: "self", via: "TGChatEventsFilterRowIsSwitch"},
        isDisclosure: {from: "self", via: "TGChatEventsFilterRowIsDisclosure"}, isCheck: {from: "self", via: "TGChatEventsFilterRowIsCheck"}}},
    categories: {model: "NSDictionary", access: "dictionary", imports: ["TGChatEventsFilterFields.h"],
      fields: {rowId: {position: true}, title: {from: "self", via: "TGChatEventsFilterRowTitle"}, detail: {from: "self", via: "TGChatEventsFilterRowDetail"},
        value: {from: "self", via: "TGChatEventsFilterRowValue"}, isSwitch: {from: "self", via: "TGChatEventsFilterRowIsSwitch"},
        isDisclosure: {from: "self", via: "TGChatEventsFilterRowIsDisclosure"}, isCheck: {from: "self", via: "TGChatEventsFilterRowIsCheck"}}},
    admins: {model: "NSDictionary", access: "dictionary", imports: ["TGChatEventsFilterFields.h"],
      fields: {rowId: {position: true}, title: {from: "self", via: "TGChatEventsFilterRowTitle"}, detail: {from: "self", via: "TGChatEventsFilterRowDetail"},
        value: {from: "self", via: "TGChatEventsFilterRowValue"}, isSwitch: {from: "self", via: "TGChatEventsFilterRowIsSwitch"},
        isDisclosure: {from: "self", via: "TGChatEventsFilterRowIsDisclosure"}, isCheck: {from: "self", via: "TGChatEventsFilterRowIsCheck"}}},
  },
};

export default (
  <Screen title={{key: "Channel.AdminLogFilter.Title"}} tableStyle="grouped" fidelity="plain_rows"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPressed}}
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.donePressed, enabled: dto.canDone, bold: true}}>
    <Section>
      <FlatList data={dto.all} keyExtractor="rowId">
        <Cell title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section footer={{key: "ChatEvents.OnlySelectedKindsListed"}}>
      <FlatList data={dto.categories} keyExtractor="rowId">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isCheck} title={item.title} subtitle={item.detail} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Channel.AdminLogFilter.AdminsTitle"}} footer={{key: "ChatEvents.OnlySelectedAdminsListed"}} when={dto.hasAdmins}>
      <FlatList data={dto.admins} keyExtractor="rowId">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
        <Cell when={item.isCheck} title={item.title} subtitle={item.detail} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
