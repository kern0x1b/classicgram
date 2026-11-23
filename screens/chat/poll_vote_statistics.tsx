import type { ScreenContract } from "uigen";
import { Screen, Section, Component } from "uigen";

export const contract: ScreenContract = {
  content: {isLoading: "bool", hasChart: "bool", chartPoints: "texts", leftDateText: "text", rightDateText: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "PollStats.Title"}} tableStyle="plain" fidelity="media_list">
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, empty: {key: "Chat.NotEnoughVotesYet"}}}>
      <Component when={dto.hasChart}
        data={{type: "TGTableChartData", factory: "dataWithPoints:leftDate:rightDate:", args: [dto.chartPoints, dto.leftDateText, dto.rightDateText]}}
        height={220} />
    </Section>
  </Screen>
);
