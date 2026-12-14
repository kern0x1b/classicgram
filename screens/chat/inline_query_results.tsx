import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {screenTitle: "text", buttonTitle: "text", hasButton: "bool", results: {list: "item"}, hasMore: "bool"},
  item: {position: "int64", result: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    buttonTitle: {bridge: "buttonTitle", args: []},
    hasButton: {bridge: "hasButton", args: []},
    hasMore: {bridge: "hasMore", args: []},
  },
  list: {items: "results", model: "TGInlineResultItem", access: "object", imports: ["TGInlineResultItem.h"],
    fields: {position: {position: true}, result: {from: "self"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="settings_grouped" background="clear">
    <Section when={dto.hasButton}>
      <Cell title={dto.buttonTitle} onPress={delegate.buttonPressed} />
    </Section>
    <Section hasMore={dto.hasMore} onLoadMore={delegate.loadMoreResults}>
      <FlatList data={dto.results} keyExtractor="position">
        <Component data={{type: "TGTableInlineResultData", factory: "dataWithResult:", args: [item.result]}} height={44}
          onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
