import type { ScreenContract } from "uigen";
import { Screen, Section } from "uigen";

export const contract: ScreenContract = {
  content: {screenTitle: "text", body: "object"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section richFooter={dto.body} onFooterLink={delegate.openLink} />
  </Screen>
);
