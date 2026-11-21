import type { ScreenContract } from "uigen";
import { Screen, Section, Bar, Chips, Button } from "uigen";

export const contract: ScreenContract = {
  content: {chatTitles: "texts", chatType: "int", scopeHeight: "int", scopeTitle: "text", senderTitle: "text", scoped: "bool", isGroup: "bool", sheetTitle: "text", senderOptions: "texts", tags: {list: "item"}},
  item: {title: "text", image: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    chatTitles: {bridge: "chatTitles", args: []},
    chatType: {bridge: "chatType", args: []},
    scopeHeight: {bridge: "filterHeight", args: []},
    scopeTitle: {bridge: "scopeTitle", args: []},
    senderTitle: {bridge: "senderTitle", args: []},
    scoped: {bridge: "isScoped", args: []},
    isGroup: {bridge: "isGroup", args: []},
    sheetTitle: {bridge: "sheetTitle", args: []},
  },
  sheets: {senderOptions: {bridge: "senderOptions", args: []}},
  list: {items: "tags", model: "AcmeTag", access: "object", imports: ["AcmeTag.h"],
    fields: {title: {from: "title"}, image: {from: "image"}}},
};

export default (
  <Screen title={{key: "Search.Title"}} tableStyle="plain" fidelity="settings_grouped_reload">
    <Section>
      <Bar height={34}>
        <Chips items={dto.chatTitles} selected={dto.chatType} onChange={delegate.selectChatType} />
        <Chips items={dto.tags} onChange={delegate.selectTag} when={dto.scoped} />
        <Button title={dto.scopeTitle} selected={dto.scoped} onPress={delegate.leaveScope} when={dto.scoped} />
      </Bar>
    </Section>
    <Section header={{key: "Search.Sender"}}>
      <Bar height={dto.scopeHeight}>
        <Button title={dto.senderTitle} onPress={delegate.senderTapped}
          sheet={{title: dto.sheetTitle, options: dto.senderOptions, onSelect: delegate.applySender}} when={dto.isGroup} />
      </Bar>
    </Section>
  </Screen>
);
