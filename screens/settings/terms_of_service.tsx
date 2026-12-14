import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {body: "object", canAccept: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {canAccept: {bridge: "canAccept", args: []}},
};

export default (
  <Screen title={{key: "Login.TermsOfServiceHeader"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Call.Accept"}, onPress: delegate.acceptTapped, enabled: dto.canAccept}}>
    <Section richFooter={dto.body} onFooterLink={delegate.openLink}>
      <Cell id="decline" title={{key: "Call.Decline"}} destructive onPress={delegate.confirmDecline} />
    </Section>
  </Screen>
);
