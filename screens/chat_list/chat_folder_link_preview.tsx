import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {chats: {list: "item"}, screenTitle: "text", joinTitle: "text", canJoin: "bool", needsJoinAction: "bool", missingTitle: "text", addedText: "text"},
  item: {chatId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, joinTitle: {bridge: "joinTitle", args: []}, canJoin: {bridge: "canJoin", args: []}, needsJoinAction: {bridge: "needsJoinAction", args: []}, missingTitle: {bridge: "missingTitle", args: []}, addedText: {bridge: "addedText", args: []}},
  list: {items: "chats", model: "NSDictionary", access: "dictionary", imports: ["TGChatFolderLinkPreviewFields.h"],
    fields: {chatId: {from: "id", via: "TGChatFolderLinkPreviewChatId"}, title: {from: "title", via: "TGChatFolderLinkPreviewTitle"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped"
    bottomButton={{title: dto.joinTitle, onPress: delegate.joinPressed, enabled: dto.canJoin, visible: dto.needsJoinAction}}>
    <Section header={dto.missingTitle} footer={dto.addedText}>
      <FlatList data={dto.chats} keyExtractor="chatId">
        <Cell title={item.title} accessory="avatar" chatId={item.chatId} value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
