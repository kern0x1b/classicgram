import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput, Map } from "uigen";
import { styles } from "../../styles/business";

export const contract: ScreenContract = {
  content: {addressText: "text", hasPoint: "bool", latitude: "double", longitude: "double", deleteShown: "bool"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadBusinessSettings"}}},
  save: {bridge: "saveAddress", args: ["addressText", "latitude", "longitude", "hasPoint"],
    guard: {blankWhen: {text: "addressText", flag: "hasPoint"}, alert: {key: "BusinessLocationSetup.ErrorAddressEmpty.Text"}},
    success: "pop", failure: {toast: {key: "Toast.CouldNotSaveBusinessLocation"}}},
  derived: {deleteShown: {bridge: "deleteRowShownWithAddressText", args: ["addressText", "hasPoint"]}},
};

export default (
  <Screen title={{key: "Business.Location"}} rightItem={{title: {key: "Common.Save"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={{key: "BusinessLocationSetup.Text"}}>
      <TextInput value={dto.addressText} onChangeText={delegate.setAddressText} maxLength={96} style={styles.field} />
    </Section>
    <Section>
      <Cell title={{key: "BusinessLocationSetup.SetLocationOnMap"}} accessory="switch" value={dto.hasPoint} onValueChange={delegate.setPointOn} />
      <Map when={dto.hasPoint} height={160} latitude={dto.latitude} longitude={dto.longitude}
        onPress={{navigate: {to: "LocationPicker", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}}} />
    </Section>
    <Section when={dto.deleteShown}>
      <Cell title={{key: "BusinessLocationSetup.DeleteLocation"}} destructive onPress={delegate.clearLocation} />
    </Section>
  </Screen>
);
