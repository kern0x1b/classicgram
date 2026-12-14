import type { ScreenContract } from "uigen";
import { Screen, Section, Segmented, FlatList, Component, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {reactors: {list: "item"}, reactorsTitle: "text", filterTitles: "texts", selectedFilterIndex: "int", isLoading: "bool", hasMoreRows: "bool", loadFailed: "bool", loadFailedEmpty: "bool"},
  item: {position: "int", name: "text", emoji: "text", senderId: "int64", photo: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    reactorsTitle: {bridge: "reactorsTitle", args: []},
    filterTitles: {bridge: "filterTitles", args: []},
    selectedFilterIndex: {bridge: "selectedFilterIndex", args: []},
    isLoading: {bridge: "isLoading", args: []},
    hasMoreRows: {bridge: "hasMoreRows", args: []},
    loadFailed: {bridge: "loadFailed", args: []},
    loadFailedEmpty: {bridge: "loadFailedEmpty", args: []},
  },
  list: {items: "reactors", model: "TGReactionRowData", access: "object", imports: ["TGReactionRowData.h"],
    fields: {position: {position: true}, name: {from: "name"}, emoji: {from: "emoji"}, senderId: {from: "senderId"}, photo: {from: "photo"}}},
};

export default (
  <Screen title={dto.reactorsTitle} tableStyle="plain" fidelity="plain_rows"
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.close}}>
    <Segmented placement="bar" background="plate" inset={8} shownAbove={2} touch="down" style="buttonGroup"
      items={dto.filterTitles} selected={dto.selectedFilterIndex} onChange={delegate.selectFilter} />
    <Section id="reactors" status={{loading: {key: "Channel.NotificationLoading"}, empty: {key: "ReactionPicker.NobodyHasReactedYet"}, loadingWhen: dto.isLoading, failed: {key: "Stats.LoadFailed"}, failedWhen: dto.loadFailedEmpty}}
      hasMore={dto.hasMoreRows} onLoadMore={delegate.loadMoreRows}>
      <FlatList data={dto.reactors} keyExtractor="position">
        <Component data={{type: "TGReactionRowData", factory: "dataWithName:emoji:senderId:photo:", args: [item.name, item.emoji, item.senderId, item.photo]}}
          height={51} onPress={{select: true}} onLongPress={{longPress: true}} />
      </FlatList>
      <Cell when={dto.loadFailed} title={{key: "Common.Retry"}} onPress={delegate.retryLoadMore} />
    </Section>
  </Screen>
);
