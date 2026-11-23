import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {values: {list: "item"}},
  item: {position: "int64", title: "text", detail: "text", isFragment: "bool", isPlain: "bool"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "values", model: "NSArray", access: "object", imports: ["TGGiftValueFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGGiftValueTitle"}, detail: {from: "self", via: "TGGiftValueDetail"}, isFragment: {from: "self", via: "TGGiftValueIsFragment"}, isPlain: {from: "self", via: "TGGiftValueIsPlain"}}},
};

export default (
  <Screen title={{key: "Gift.View.Value"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "Stars.UpgradedGiftInfoFooter"}}>
      <FlatList data={dto.values} keyExtractor="position">
        <Cell when={item.isFragment} title={item.title} accessory="link" onPress={{select: true}} />
        <Cell when={item.isPlain} title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
  </Screen>
);
