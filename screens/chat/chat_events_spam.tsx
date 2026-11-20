import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {entries: {list: "item"}, canReport: "bool"},
  item: {rowId: "int", title: "text", subtitle: "text", reportable: "bool", plain: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {canReport: {bridge: "canReport", args: []}},
  list: {items: "entries", model: "NSDictionary", access: "dictionary", imports: ["TGChatEventsSpamFields.h"],
    fields: {rowId: {position: true}, title: {from: "self", via: "TGChatEventsSpamTitle"}, subtitle: {from: "self", via: "TGChatEventsSpamSubtitle"},
      reportable: {from: "self", via: "TGChatEventsSpamIsReportable"}, plain: {from: "self", via: "TGChatEventsSpamIsPlain"}}},
};

export default (
  <Screen title={{key: "Group.AdminLog.AntiSpamTitle"}} tableStyle="grouped" fidelity="plain_rows"
    rightItem={{title: {key: "ReportPeer.Report"}, onPress: delegate.reportPressed, enabled: dto.canReport, bold: true}}>
    <Section header={{key: "ChatEvents.RemovedByTheFilter"}} footer={{key: "ChatEvents.ReportFalsePositivesFooter"}}>
      <FlatList data={dto.entries} keyExtractor="rowId">
        <Cell when={item.reportable} title={item.title} subtitle={item.subtitle} accessory="checkmark" value={item.selected} onPress={{select: true}} />
        <Cell when={item.plain} title={item.title} subtitle={item.subtitle} />
      </FlatList>
    </Section>
  </Screen>
);
