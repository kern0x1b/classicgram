import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {gifts: {list: "item"}, screenTitle: "text"},
  item: {position: "int64", title: "text", detail: "text", isDisclosure: "bool", isPlain: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}},
  list: {items: "gifts", model: "NSArray", access: "object", imports: ["TGUpgradedGiftInfoFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGUpgradedGiftInfoTitle"}, detail: {from: "self", via: "TGUpgradedGiftInfoDetail"}, isDisclosure: {from: "self", via: "TGUpgradedGiftInfoIsDisclosure"}, isPlain: {from: "self", via: "TGUpgradedGiftInfoIsPlain"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.gifts} keyExtractor="position">
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isPlain} title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
  </Screen>
);
