import type { ScreenContract } from "uigen";
import { Screen, SectionList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}},
  item: {
    identifier: "text", sectionTitle: "text", title: "text", detail: "text",
    isRating: "bool", isDestructive: "bool", isDisclosure: "bool", isAction: "bool", isValue: "bool",
  },
  load: {bridge: "loadWithCompletion"},
  list: {items: "rows", model: "TGMessageInfoRowModel", access: "object", imports: ["TGMessageInfoRowModel.h"],
    fields: {
      identifier: {from: "identifier"}, sectionTitle: {from: "sectionTitle"},
      title: {from: "title"}, detail: {from: "detail"},
      isRating: {from: "isRating"}, isDestructive: {from: "isDestructive"},
      isDisclosure: {from: "isDisclosure"}, isAction: {from: "isAction"}, isValue: {from: "isValue"},
    }},
};

export default (
  <Screen title={{key: "Chat.MessageInfo"}} tableStyle="grouped" fidelity="settings_grouped">
    <SectionList data={dto.rows} keyExtractor="identifier" sectionExtractor="sectionTitle">
      <Component when={item.isRating}
        data={{type: "TGMessageInfoRatingData", factory: "dataWithTitle:changed:", args: [item.title]}}
        height={44} onChange={{change: true}} />
      <Cell when={item.isDestructive} title={item.title} destructive onPress={{select: true}} />
      <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      <Cell when={item.isAction} title={item.title} onPress={{select: true}} />
      <Cell when={item.isValue} title={item.title} detail={item.detail} />
    </SectionList>
  </Screen>
);
