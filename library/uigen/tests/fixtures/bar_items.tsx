import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {isEditing: "bool", showsCancel: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload"
    leftItems={[{title: {key: "Common.Cancel"}, onPress: delegate.cancelTapped, visible: dto.showsCancel}, {title: {key: "Common.Edit"}, onPress: {dismiss: true}}]}
    rightItems={[{title: {key: "Common.Add"}, onPress: delegate.addTapped, bold: false}, {title: {key: "Common.Done"}, onPress: delegate.donePicker, enabled: dto.isEditing}]}>
    <Section>
      <Cell title={{key: "VenueSetup.SetLocationOnMap"}} onPress={delegate.openMap} />
    </Section>
  </Screen>
);
