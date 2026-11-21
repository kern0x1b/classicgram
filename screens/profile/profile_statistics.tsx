import type { ScreenContract } from "uigen";
import { Screen, Section, SectionList, Segmented, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    loadError: "text", loading: "bool", didFail: "bool",
    modeIndex: "int", modeTitles: "texts", rows: {list: "item"}, showEmpty: "bool",
  },
  item: {
    identifier: "text", sectionTitle: "text", title: "text", detail: "text", subtitle: "text",
    points: "object", leftDate: "text", rightDate: "text", name: "text", count: "text",
    fraction: "double", userId: "int64",
    isChart: "bool", isError: "bool", isValue: "bool", isRecent: "bool",
    isPosterTap: "bool", isPosterPlain: "bool", isPersonTap: "bool", isPersonPlain: "bool",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    loadError: {bridge: "loadError", args: []},
    loading: {bridge: "loading", args: []},
    didFail: {bridge: "didFail", args: []},
    modeIndex: {bridge: "modeIndex", args: []},
    modeTitles: {bridge: "modeTitles", args: []},
    showEmpty: {bridge: "showEmpty", args: []},
  },
  list: {items: "rows", model: "TGStatisticsRowModel", access: "object", imports: ["TGStatisticsRowModel.h"],
    fields: {
      identifier: {from: "identifier"}, sectionTitle: {from: "sectionTitle"}, title: {from: "title"},
      detail: {from: "detail"}, subtitle: {from: "subtitle"}, points: {from: "points"},
      leftDate: {from: "leftDate"}, rightDate: {from: "rightDate"}, name: {from: "name"},
      count: {from: "count"}, fraction: {from: "fraction"}, userId: {from: "userId"},
      isChart: {from: "isChart"}, isError: {from: "isError"}, isValue: {from: "isValue"},
      isRecent: {from: "isRecent"}, isPosterTap: {from: "isPosterTap"},
      isPosterPlain: {from: "isPosterPlain"}, isPersonTap: {from: "isPersonTap"},
      isPersonPlain: {from: "isPersonPlain"},
    }},
};

export default (
  <Screen title={{key: "Stats.Statistics"}} tableStyle="plain" fidelity="media_list">
    <Segmented placement="bar" background="plate" inset={10} touch="down" style="buttonGroup"
      items={dto.modeTitles} selected={dto.modeIndex} onChange={delegate.selectMode} />
    <Section when={dto.loading}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.loading,
        failed: dto.loadError, failedWhen: dto.didFail}} />
    <SectionList data={dto.rows} keyExtractor="identifier" sectionExtractor="sectionTitle">
      <Component when={item.isChart}
        data={{type: "TGTableChartData", factory: "dataWithPoints:leftDate:rightDate:", args: [item.points, item.leftDate, item.rightDate]}}
        height={128} />
      <Cell when={item.isError} title={item.title} detail={item.detail} tone="muted" />
      <Cell when={item.isValue} title={item.title} detail={item.detail} />
      <Cell when={item.isRecent} title={item.title} subtitle={item.subtitle} accessory="disclosure" onPress={{select: true}} />
      <Component when={item.isPosterTap}
        data={{type: "TGTableRankedBarData", factory: "dataWithName:subtitle:count:fraction:userId:", args: [item.name, item.subtitle, item.count, item.fraction, item.userId]}}
        height={49} onPress={{select: true}} />
      <Component when={item.isPosterPlain}
        data={{type: "TGTableRankedBarData", factory: "dataWithName:subtitle:count:fraction:userId:", args: [item.name, item.subtitle, item.count, item.fraction, item.userId]}}
        height={49} />
      <Cell when={item.isPersonTap} title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
      <Cell when={item.isPersonPlain} title={item.title} subtitle={item.subtitle} />
    </SectionList>
    <Section when={dto.showEmpty}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.loading,
        failed: dto.loadError, failedWhen: dto.didFail, empty: {key: "Stats.Boosts.NoBoostersYet"}}} />
  </Screen>
);
