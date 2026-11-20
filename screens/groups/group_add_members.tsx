import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, SearchBar } from "uigen";

export const contract: ScreenContract = {
  content: {canAdd: "bool", isSearching: "bool", statusText: "text", users: {list: "item"}},
  item: {rowId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {canAdd: {bridge: "canAdd", args: []}, statusText: {bridge: "statusText", args: []}, isSearching: {bridge: "isSearching", args: []}},
  list: {items: "users", model: "TDUser", access: "object", imports: ["TDUser.h", "TGGroupAddMembersFields.h"],
    fields: {rowId: {position: true}, title: {from: "self", via: "TGGroupAddMembersName"}, subtitle: {from: "self", via: "TGGroupAddMembersSubtitle"}}},
};

export default (
  <Screen title={{key: "Group.Members.AddMembers"}} tableStyle="plain" fidelity="settings_grouped"
    rightItem={{title: {key: "Contacts.AddContact"}, onPress: delegate.addPicked, enabled: dto.canAdd, bold: false}}>
    <SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.setSearchText} />
    <Section footer={dto.statusText} status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isSearching}}>
      <FlatList data={dto.users} keyExtractor="rowId">
        <Cell title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
