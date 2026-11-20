import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    summaryRows: {list: "item"},
    actionRows: {list: "item"},
    boosterRows: {list: "item"},
    featureRows: {list: "item"},
    summaryFooter: "text",
    hasStatus: "bool",
    hasBoosters: "bool",
    hasFeatureRows: "bool",
    canLoadMoreBoosters: "bool"
  },
  item: {identifier: "text", title: "text", detail: "text", hasAction: "bool", isPlain: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    summaryFooter: {bridge: "summaryFooter", args: []},
    hasStatus: {bridge: "hasStatus", args: []},
    hasBoosters: {bridge: "hasBoosters", args: []},
    hasFeatureRows: {bridge: "hasFeatureRows", args: []},
    canLoadMoreBoosters: {bridge: "canLoadMoreBoosters", args: []}
  },
  lists: {
    summaryRows: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileBoostsFields.h"],
      fields: {identifier: {from: "identifier", via: "TGProfileBoostsIdentifier"}, title: {from: "self", via: "TGProfileBoostsTitle"}, detail: {from: "self", via: "TGProfileBoostsDetail"}, hasAction: {from: "self", via: "TGProfileBoostsHasAction"}, isPlain: {from: "self", via: "TGProfileBoostsIsPlain"}}},
    actionRows: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileBoostsFields.h"],
      fields: {identifier: {from: "identifier", via: "TGProfileBoostsIdentifier"}, title: {from: "self", via: "TGProfileBoostsTitle"}, detail: {from: "self", via: "TGProfileBoostsDetail"}, hasAction: {from: "self", via: "TGProfileBoostsHasAction"}, isPlain: {from: "self", via: "TGProfileBoostsIsPlain"}}},
    boosterRows: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileBoostsFields.h"],
      fields: {identifier: {from: "identifier", via: "TGProfileBoostsIdentifier"}, title: {from: "self", via: "TGProfileBoostsTitle"}, detail: {from: "self", via: "TGProfileBoostsDetail"}, hasAction: {from: "self", via: "TGProfileBoostsHasAction"}, isPlain: {from: "self", via: "TGProfileBoostsIsPlain"}}},
    featureRows: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileBoostsFields.h"],
      fields: {identifier: {from: "identifier", via: "TGProfileBoostsIdentifier"}, title: {from: "self", via: "TGProfileBoostsTitle"}, detail: {from: "self", via: "TGProfileBoostsDetail"}, hasAction: {from: "self", via: "TGProfileBoostsHasAction"}, isPlain: {from: "self", via: "TGProfileBoostsIsPlain"}}}
  },
};

export default (
  <Screen title={{key: "Stats.Boosts"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={dto.summaryFooter}>
      <FlatList data={dto.summaryRows} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section when={dto.hasStatus}>
      <FlatList data={dto.actionRows} keyExtractor="identifier">
        <Cell title={item.title} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "ChannelBoost.BoostedBySectionHeader"}} when={dto.hasBoosters}
      hasMore={dto.canLoadMoreBoosters} onLoadMore={delegate.loadMoreBoosters}>
      <FlatList data={dto.boosterRows} keyExtractor="identifier">
        <Cell when={item.hasAction} title={item.title} detail={item.detail} onPress={{select: true}} />
        <Cell when={item.isPlain} title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section header={{key: "ChannelBoost.LevelUnlocksSectionHeader"}} when={dto.hasFeatureRows}>
      <FlatList data={dto.featureRows} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
  </Screen>
);
