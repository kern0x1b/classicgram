import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {shortcuts: {list: "item"}},
  item: {position: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "shortcuts", model: "TDQuickReplyShortcut", access: "object", imports: ["TDQuickReplyShortcut.h", "TGQuickReplyShortcutFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGQuickReplyShortcutTitle"}, subtitle: {from: "self", via: "TGQuickReplyShortcutDetail"}}},
};

export default (
  <Screen title={{key: "Premium.Business.Replies.Title"}} tableStyle="plain" fidelity="media_list" editable={true}>
    <Section status={{empty: {key: "QuickReplies.EmptyState.Text"}}} removeTitle={{key: "Common.Delete"}} onRemove={delegate.deleteShortcutAt} onReorder={delegate.moveFrom}>
      <FlatList data={dto.shortcuts} keyExtractor="position">
        <Cell title={item.title} subtitle={item.subtitle} onPress={{select: true}} onAccessoryPress={{accessory: true}} />
      </FlatList>
    </Section>
  </Screen>
);
