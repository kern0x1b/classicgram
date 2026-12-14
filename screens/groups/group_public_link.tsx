import type { ScreenContract } from "uigen";
import { Screen, Section, TextInput, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    chats: {list: "item"},
    linkName: "text", statusText: "text", prefixText: "text", chatDetail: "text",
    isAvailable: "bool", statusFailed: "bool", canSave: "bool", hasExistingUsername: "bool", hasPublicChats: "bool",
  },
  item: {identifier: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    linkName: {bridge: "linkName", args: []},
    statusText: {bridge: "statusText", args: []},
    prefixText: {bridge: "prefixText", args: []},
    chatDetail: {bridge: "chatDetail", args: []},
    isAvailable: {bridge: "isAvailable", args: []},
    statusFailed: {bridge: "statusFailed", args: []},
    canSave: {bridge: "canSave", args: []},
    hasExistingUsername: {bridge: "hasExistingUsername", args: []},
    hasPublicChats: {bridge: "hasPublicChats", args: []},
  },
  list: {items: "chats", model: "TGPublicChatRowModel", access: "object", imports: ["TGPublicChatRowModel.h"],
    fields: {identifier: {from: "identifier"}, title: {from: "title"}}},
};

export default (
  <Screen title={{key: "GroupInfo.PublicLink"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Conversation.LinkDialogSave"}, onPress: delegate.save, enabled: dto.canSave}}>
    <Section header={{key: "Channel.Edit.LinkItem"}} footer={dto.statusText} footerPositive={dto.isAvailable} footerNegative={dto.statusFailed}>
      <TextInput value={dto.linkName} placeholder={{key: "Group.PublicLink.Placeholder"}} onChangeText={delegate.setLinkName}
        prefix={dto.prefixText} sanitize="username" exact fill focus debounce={0.4} onDebounce={delegate.runCheck} />
    </Section>
    <Section when={dto.hasExistingUsername}>
      <Cell title={{key: "GroupInfo.RemovePublicLink"}} destructive onPress={delegate.removePublicLink} />
    </Section>
    <Section when={dto.hasPublicChats} header={{key: "Group.PublicLink.YourPublicLinks"}}>
      <FlatList data={dto.chats} keyExtractor="identifier">
        <Cell title={item.title} detail={dto.chatDetail} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
