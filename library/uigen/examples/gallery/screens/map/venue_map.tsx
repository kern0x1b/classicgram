import type { ScreenContract } from "uigen";
import { Screen, Section, Map } from "uigen";

export const contract: ScreenContract = {
  content: {latitude: "number", longitude: "number"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadVenue"}}},
};

export default (
  <Screen title={{key: "VenueMap.Title"}} tableStyle="plain" fidelity="settings_grouped">
    <Section>
      <Map height={220} latitude={dto.latitude} longitude={dto.longitude} onPress={delegate.openFullMap} />
    </Section>
  </Screen>
);
