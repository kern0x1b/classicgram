import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {giveaways: {list: "item"}},
  item: {giveawayId: "int64", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "giveaways", model: "TDPrepaidGiveaway", access: "object", imports: ["TDPrepaidGiveaway.h", "TGPrepaidGiveawayFields.h"],
    fields: {giveawayId: {from: "identifier"}, title: {from: ["prize", "winnerCount"], via: "TGPrepaidGiveawayTitle"}, detail: {from: ["prize", "winnerCount"], via: "TGPrepaidGiveawayDetail"}}},
};

export default (
  <Screen title={{key: "Stats.Boosts.PrepaidGiveawaysTitle"}} tableStyle="grouped" fidelity="settings_leading">
    <Section footer={{key: "Stats.Boosts.PrepaidGiveawaysInfo"}}>
      <FlatList data={dto.giveaways} keyExtractor="giveawayId">
        <Cell title={item.title} accessory="disclosure" detail={item.detail} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
