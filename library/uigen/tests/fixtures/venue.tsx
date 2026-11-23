import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput, Map } from "uigen";

export const contract: ScreenContract = {
  content: {addressText: "text", hasPoint: "bool", latitude: "double", longitude: "double", deleteShown: "bool"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadVenueSettings"}}},
  save: {bridge: "saveAddress", args: ["addressText", "latitude", "longitude", "hasPoint"],
    guard: {blankWhen: {text: "addressText", flag: "hasPoint"}, alert: {key: "VenueSetup.ErrorAddressEmpty.Text"}},
    success: {pop: true, toast: {key: "Toast.VenueSaved"}}, failure: {toast: {key: "Toast.CouldNotSaveVenue"}}},
  derived: {deleteShown: {bridge: "deleteRowShownWithAddressText", args: ["addressText", "hasPoint"]}},
  targets: {LocationPicker: {class: "AcmeLocationPickerViewController", init: ["initWithHasPoint", "latitude", "longitude"], params: ["hasPoint", "latitude", "longitude"], result: {selector: "onPicked", args: ["latitude", "longitude"]}}},
};

export default (
  <Screen title={{key: "Venue.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload"
    rightItem={{title: {key: "Common.Save"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={{key: "VenueSetup.Text"}}>
      <TextInput value={dto.addressText} placeholder={{key: "VenueSetup.AddressPlaceholder"}} onChangeText={delegate.setAddressText} maxLength={96} fill />
    </Section>
    <Section>
      <Cell title={{key: "VenueSetup.SetLocationOnMap"}} accessory="switch" value={dto.hasPoint}
        onValueChange={{navigate: {to: "LocationPicker", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}, off: delegate.setPointOff}} />
      <Map when={dto.hasPoint} height={160} latitude={dto.latitude} longitude={dto.longitude}
        onPress={{navigate: {to: "LocationPicker", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}}} />
    </Section>
    <Section when={dto.deleteShown}>
      <Cell title={{key: "VenueSetup.DeleteLocation"}} destructive onPress={delegate.clearLocation} />
    </Section>
  </Screen>
);
