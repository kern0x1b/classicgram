import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {screenTitle: "text", buttonTitle: "text", hasButton: "bool", results: {list: "item"}, hasMore: "bool"},
  item: {position: "int64", title: "text", subtitle: "text", result: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    buttonTitle: {bridge: "buttonTitle", args: []},
    hasButton: {bridge: "hasButton", args: []},
    hasMore: {bridge: "hasMore", args: []},
  },
  list: {items: "results", model: "TGInlineResultItem", access: "object", imports: ["TGInlineResultItem.h", "TGInlineResultFields.h"],
    fields: {position: {position: true}, title: {from: "self", via: "TGInlineResultTitle"}, subtitle: {from: "self", via: "TGInlineResultSubtitle"}, result: {from: "self", via: "TGInlineResultObject"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="settings_grouped" background="clear">
    <Section when={dto.hasButton}>
      <Cell title={dto.buttonTitle} accessory="link" align="center" onPress={delegate.buttonPressed} />
    </Section>
    <Section hasMore={dto.hasMore} onLoadMore={delegate.loadMoreResults}>
      <FlatList data={dto.results} keyExtractor="position">
        <Cell title={item.title} subtitle={item.subtitle} accessory="avatar" result={item.result} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
