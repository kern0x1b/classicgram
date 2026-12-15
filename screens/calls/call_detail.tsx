import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {calls: {list: "item"}, peerName: "text", kindText: "text", callsHeader: "text", userId: "int64"},
  item: {position: "int64", title: "text", dateText: "text", arrow: "object", missed: "bool", answered: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    peerName: {bridge: "peerName", args: []},
    kindText: {bridge: "kindText", args: []},
    callsHeader: {bridge: "callsHeader", args: []},
    userId: {bridge: "userId", args: []},
  },
  list: {items: "calls", model: "TGCallHistoryItem", access: "object", imports: ["TGCallHistoryItem.h", "TGCallsDetailFields.h"],
    fields: {
      position: {position: true},
      title: {from: "self", via: "TGCallsDetailCallTitle"},
      dateText: {from: "self", via: "TGCallsDetailCallDate"},
      arrow: {from: "self", via: "TGCallsDetailCallImage"},
      missed: {from: "self", via: "TGCallsDetailCallMissed"},
      answered: {from: "self", via: "TGCallsDetailCallAnswered"},
    }},
};

export default (
  <Screen title={dto.peerName} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <Cell title={dto.peerName} subtitle={dto.kindText} accessory="avatar" userId={dto.userId} disclosed={true} onPress={delegate.openProfile} />
    </Section>
    <Section header={dto.callsHeader}>
      <FlatList data={dto.calls} keyExtractor="position">
        <Cell when={item.missed} image={item.arrow} title={item.title} subtitle={item.dateText} tone="destructive" />
        <Cell when={item.answered} image={item.arrow} title={item.title} subtitle={item.dateText} />
      </FlatList>
    </Section>
    <Section>
      <Cell title={{key: "Conversation.Call"}} onPress={delegate.confirmCall} />
      <Cell title={{key: "UserInfo.SendMessage"}} onPress={delegate.openConversation} />
      <Cell title={{key: "ContactInfo.Title"}} onPress={delegate.openProfile} />
    </Section>
  </Screen>
);
