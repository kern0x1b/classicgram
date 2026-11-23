import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {details: {list: "item"}, actions: {list: "item"}, screenTitle: "text", commentText: "text", actionsCommentText: "text", hasActions: "bool", actionsEnabled: "bool"},
  item: {identifier: "text", title: "text", detail: "text", muted: "bool", destructive: "bool", accent: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, commentText: {bridge: "commentText", args: []}, actionsCommentText: {bridge: "actionsCommentText", args: []}, hasActions: {bridge: "hasActions", args: []}, actionsEnabled: {bridge: "actionsEnabled", args: []}},
  lists: {
    details: {model: "TGStarsDetailRowModel", access: "object", imports: ["TGStarsDetailRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, muted: {from: "muted"}, destructive: {from: "destructive"}, accent: {from: "accent"}}},
    actions: {model: "TGStarsDetailRowModel", access: "object", imports: ["TGStarsDetailRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, muted: {from: "muted"}, destructive: {from: "destructive"}, accent: {from: "accent"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped_lines">
    <Section footer={dto.commentText}>
      <FlatList data={dto.details} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section footer={dto.actionsCommentText} when={dto.hasActions}>
      <FlatList data={dto.actions} keyExtractor="identifier">
        <Cell when={item.muted} title={item.title} detail={item.detail} enabled={dto.actionsEnabled} accessory="link" tone="muted" onPress={{select: true}} />
        <Cell when={item.destructive} title={item.title} detail={item.detail} enabled={dto.actionsEnabled} accessory="link" tone="destructive" onPress={{select: true}} />
        <Cell when={item.accent} title={item.title} detail={item.detail} enabled={dto.actionsEnabled} accessory="link" tone="accent" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
