import type { ScreenContract } from "uigen";
import { Screen, Section, Component } from "uigen";

export const contract: ScreenContract = {
  content: {summary: "object"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "SummaryCard.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <Component data={dto.summary} height={96} onPress={delegate.openSummary} />
    </Section>
  </Screen>
);
