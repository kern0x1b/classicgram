import type { ScreenContract } from "uigen";
import { Screen, Section, SearchBar, Segmented, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    members: {list: "item"},
    screenTitle: "text",
    modeTitles: "texts",
    mode: "int",
    sectionCaption: "text",
    hasManageActions: "bool",
    isLoading: "bool",
    loadFailed: "bool",
    hasMoreMembers: "bool",
  },
  item: {avatarId: "int64", name: "text", subtitle: "text", role: "text",
    online: "bool", offline: "bool", chatOnline: "bool", chatOffline: "bool",
    isRetry: "bool", isEmpty: "bool", emptyTitle: "text", emptyHelp: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    modeTitles: {bridge: "modeTitles", args: []},
    mode: {bridge: "mode", args: []},
    sectionCaption: {bridge: "sectionCaption", args: []},
    hasManageActions: {bridge: "hasManageActions", args: []},
    isLoading: {bridge: "isLoading", args: []},
    loadFailed: {bridge: "loadFailed", args: []},
    hasMoreMembers: {bridge: "hasMoreMembers", args: []},
  },
  list: {items: "members", model: "NSDictionary", access: "dictionary", imports: ["TGGroupMemberFields.h"],
    fields: {
      avatarId: {from: "id", via: "TGGroupMemberAvatarId"},
      name: {from: "name", via: "TGGroupMemberName"},
      subtitle: {from: "self", via: "TGGroupMemberSubtitle"},
      role: {from: "self", via: "TGGroupMemberRole"},
      online: {from: "self", via: "TGGroupMemberOnline"},
      offline: {from: "self", via: "TGGroupMemberOffline"},
      chatOnline: {from: "self", via: "TGGroupMemberChatOnline"},
      chatOffline: {from: "self", via: "TGGroupMemberChatOffline"},
      isRetry: {from: "self", via: "TGGroupMemberIsRetry"},
      isEmpty: {from: "self", via: "TGGroupMemberIsEmpty"},
      emptyTitle: {from: "emptyTitle", via: "TGGroupMemberEmptyText"},
      emptyHelp: {from: "emptyHelp", via: "TGGroupMemberEmptyText"},
    }},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="settings_grouped"
    rightItem={{title: {key: "Media.LimitedAccessManage"}, onPress: delegate.manageTapped, visible: dto.hasManageActions, bold: false}}>
    <Segmented items={dto.modeTitles} selected={dto.mode} onChange={delegate.selectMode}
      placement="bar" background="plate" inset={8} touch="down" style="buttonGroup" />
    <SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.searchChanged} />
    <Section header={dto.sectionCaption}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading,
               failed: {key: "Group.Members.LoadFailed"}, failedWhen: dto.loadFailed}}
      hasMore={dto.hasMoreMembers} onLoadMore={delegate.loadMoreMembers}>
      <FlatList data={dto.members} keyExtractor="avatarId">
        <Cell when={item.online} title={item.name} subtitle={item.subtitle} accessory="avatar" userId={item.avatarId} trailing={item.role} detailTone="accent" onPress={{select: true}} onLongPress={{longPress: true}} />
        <Cell when={item.offline} title={item.name} subtitle={item.subtitle} accessory="avatar" userId={item.avatarId} trailing={item.role} onPress={{select: true}} onLongPress={{longPress: true}} />
        <Cell when={item.chatOnline} title={item.name} subtitle={item.subtitle} accessory="avatar" chatId={item.avatarId} trailing={item.role} detailTone="accent" onLongPress={{longPress: true}} />
        <Cell when={item.chatOffline} title={item.name} subtitle={item.subtitle} accessory="avatar" chatId={item.avatarId} trailing={item.role} onLongPress={{longPress: true}} />
        <Cell when={item.isRetry} title={{key: "Conversation.MessageDialogRetry"}} onPress={{select: true}} />
        <Cell when={item.isEmpty} title={item.emptyTitle} subtitle={item.emptyHelp} />
      </FlatList>
    </Section>
  </Screen>
);
