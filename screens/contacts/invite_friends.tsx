import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {canInvite: "bool", entries: {list: "item"}, inviteButtonTitle: "text"},
  item: {hasPhone: "bool", noPhone: "bool", rowId: "int64", subtitle: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {canInvite: {bridge: "canInvite", args: []}, inviteButtonTitle: {bridge: "inviteButtonTitle", args: []}},
  list: {items: "entries", model: "NSDictionary", access: "dictionary", imports: ["TGInviteFriendFields.h"],
    fields: {rowId: {position: true}, title: {from: "self", via: "TGInviteFriendName"}, subtitle: {from: "self", via: "TGInviteFriendDetail"},
      hasPhone: {from: "self", via: "TGInviteFriendHasPhone"}, noPhone: {from: "self", via: "TGInviteFriendNoPhone"}}},
};

export default (
  <Screen title={{key: "Contacts.InviteFriends"}} tableStyle="plain" fidelity="settings_grouped"
    rightItem={{title: dto.inviteButtonTitle, onPress: delegate.invite, enabled: dto.canInvite, bold: false}}>
    <Section>
      <FlatList data={dto.entries} keyExtractor="rowId">
        <Cell when={item.hasPhone} title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />
        <Cell when={item.noPhone} title={item.title} subtitle={item.subtitle} />
      </FlatList>
    </Section>
  </Screen>
);
