import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {chats: {list: "item"}, pickerTitle: "text", promptText: "text", confirmButtonTitle: "text", showsConfirm: "bool", canConfirm: "bool", showsCancel: "bool"},
  item: {chatId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {pickerTitle: {bridge: "pickerTitle", args: []}, promptText: {bridge: "promptText", args: []}, confirmButtonTitle: {bridge: "confirmButtonTitle", args: []}, showsConfirm: {bridge: "showsConfirm", args: []}, canConfirm: {bridge: "canConfirm", args: []}, showsCancel: {bridge: "showsCancel", args: []}},
  list: {items: "chats", model: "NSDictionary", access: "dictionary", imports: ["TGChatIdPickerFields.h"],
    fields: {chatId: {from: "id", via: "TGChatIdPickerChatId"}, title: {from: "title", via: "TGChatIdPickerTitle"}}},
};

export default (
  <Screen title={dto.pickerTitle} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPicker, visible: dto.showsCancel}}
    rightItem={{title: dto.confirmButtonTitle, onPress: delegate.confirm, enabled: dto.canConfirm, visible: dto.showsConfirm}}>
    <Section header={dto.promptText}>
      <FlatList data={dto.chats} keyExtractor="chatId">
        <Cell title={item.title} accessory="avatar" chatId={item.chatId} value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
