import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {wifiOnly: "bool", autoPlay: "bool", saveCopies: "bool"},
  save: {bridge: "saveToggles", args: ["wifiOnly", "autoPlay", "saveCopies"],
    failure: {toast: {key: "Toast.CouldNotSaveToggles"}}},
};

export default (
  <Screen title={{key: "Toggles.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <Section footer={{key: "Toggles.Footer"}}>
      <Cell title={{key: "Toggles.WifiOnly"}} accessory="switch" value={dto.wifiOnly} onValueChange={delegate.setWifiOnly} />
      <Cell title={{key: "Toggles.AutoPlay"}} accessory="switch" value={dto.autoPlay} onValueChange={delegate.setAutoPlay} />
    </Section>
    <Section>
      <Cell title={{key: "Toggles.SaveCopies"}} accessory="switch" value={dto.saveCopies} onValueChange={delegate.setSaveCopies} />
    </Section>
  </Screen>
);
