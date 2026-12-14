import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {deletionDate: "int64", hasAppealLink: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {deletionDate: {bridge: "deletionDate", args: []}, hasAppealLink: {bridge: "hasAppealLink", args: []}},
};

export default (
  <Screen title={{key: "FrozenAccount.Title"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Done"}, onPress: {dismiss: true}, bold: true}}>
    <Section header={{key: "FrozenAccount.Violation.Title"}} footer={{key: "FrozenAccount.Violation.Text"}} />
    <Section header={{key: "FrozenAccount.ReadOnly.Title"}} footer={{key: "FrozenAccount.ReadOnly.Text"}} />
    <Section header={{key: "FrozenAccount.Appeal.Title"}}
      footer={{key: "FrozenAccount.Appeal.Text", args: [{format: "date", source: dto.deletionDate, missing: {key: "Error.UnreadableData"}}]}}>
      <Cell when={dto.hasAppealLink} title={{key: "FrozenAccount.SubmitAppeal"}} onPress={delegate.appealPressed} />
    </Section>
  </Screen>
);
