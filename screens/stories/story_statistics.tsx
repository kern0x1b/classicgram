import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {loadError: "text", loading: "bool", didFail: "bool", rows: {list: "item"}, showEmpty: "bool"},
  item: {identifier: "text", title: "text", points: "object", leftDate: "text", rightDate: "text",
    isTitle: "bool", isChart: "bool", isError: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    loadError: {bridge: "loadError", args: []},
    loading: {bridge: "loading", args: []},
    didFail: {bridge: "didFail", args: []},
    showEmpty: {bridge: "showEmpty", args: []},
  },
  list: {items: "rows", model: "TGStatisticsGraphRowModel", access: "object", imports: ["TGStatisticsGraphRowModel.h"],
    fields: {identifier: {from: "identifier"}, title: {from: "title"}, points: {from: "points"},
      leftDate: {from: "leftDate"}, rightDate: {from: "rightDate"}, isTitle: {from: "isTitle"},
      isChart: {from: "isChart"}, isError: {from: "isError"}}},
};

export default (
  <Screen title={{key: "Stats.StoryTitle"}} tableStyle="plain" fidelity="media_list">
    <Section when={dto.loading}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.loading,
        failed: dto.loadError, failedWhen: dto.didFail}} />
    <Section when={dto.showEmpty} status={{empty: {key: "Stories.NoStatisticsYet"}}} />
    <Section>
      <FlatList data={dto.rows} keyExtractor="identifier">
        <Cell when={item.isTitle} title={item.title} titleStyle="bold15" />
        <Component when={item.isChart}
          data={{type: "TGTableChartData", factory: "dataWithPoints:leftDate:rightDate:inset:", args: [item.points, item.leftDate, item.rightDate, 8]}}
          height={156} />
        <Cell when={item.isError} title={item.title} titleStyle="regular16" tone="muted" />
      </FlatList>
    </Section>
  </Screen>
);
