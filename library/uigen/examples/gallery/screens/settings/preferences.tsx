import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {alertsEnabled: "bool", soundName: "text"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadPreferences"}}},
  save: {bridge: "savePreferences", args: ["alertsEnabled"],
    success: {toast: {key: "Toast.PreferencesSaved"}}, failure: {toast: {key: "Toast.CouldNotSavePreferences"}}},
};

export default (
  <Screen title={{key: "Preferences.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <Section footer={{key: "Preferences.AlertsFooter"}}>
      <Cell title={{key: "Preferences.Alerts"}} accessory="switch" value={dto.alertsEnabled} onValueChange={delegate.setAlertsEnabled} />
    </Section>
    <Section>
      <Cell title={{key: "Preferences.Sound"}} accessory="disclosure" trailing={dto.soundName} onPress={delegate.openSoundPicker} />
    </Section>
  </Screen>
);
