import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {library: {list: "item"}, settings: {list: "item"}, screenTitle: "text"},
  item: {identifier: "text", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}},
  lists: {
    library: {model: "TGStoryMenuRowModel", access: "object", imports: ["TGStoryMenuRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}}},
    settings: {model: "TGStoryMenuRowModel", access: "object", imports: ["TGStoryMenuRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.library} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section>
      <FlatList data={dto.settings} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
