import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {icons: {list: "item"}, footerText: "text", noneSelected: "bool"},
  item: {identifier: "int64", title: "text", image: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {footerText: {bridge: "footerText", args: []}, noneSelected: {bridge: "noneSelected", args: []}},
  list: {items: "icons", model: "NSDictionary", access: "dictionary", imports: ["TGEmojiStatusPickerFields.h"],
    fields: {
      identifier: {position: true},
      title: {from: "title", via: "TGEmojiStatusPickerTitle"},
      image: {from: "image", via: "TGEmojiStatusPickerImage"},
    }},
};

export default (
  <Screen title={{key: "Premium.EmojiStatus"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section id="none">
      <Cell title={{key: "EmojiStatusPicker.NoStatus"}} titleStyle="bold17" accessory="checkmark" value={dto.noneSelected} onPress={delegate.tapNoStatus} />
    </Section>
    <Section id="icons" footer={dto.footerText}>
      <FlatList data={dto.icons} keyExtractor="identifier">
        <Cell image={item.image} title={item.title} accessory="checkmark" value={item.selected} titleStyle="regular28" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="clear">
      <Cell id="clear_recent" title={{key: "EmojiStatusPicker.ClearRecent"}} destructive={true} enabled={true} onPress={delegate.confirmClearRecent} />
    </Section>
  </Screen>
);
