import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {minAge: "int", hasBotUsername: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "AgeVerification.Title"}} tableStyle="grouped" fidelity="settings_grouped" closesWithDone={true}>
    <Section footer={{key: "AgeVerification.Text", args: [{format: "count", source: dto.minAge}]}}>
      <Cell when={dto.hasBotUsername} title={{key: "AgeVerification.Verify"}} onPress={delegate.verifyPressed} />
    </Section>
  </Screen>
);
