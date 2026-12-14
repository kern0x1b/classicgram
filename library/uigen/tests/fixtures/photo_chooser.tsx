import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, ImagePicker, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {photo: "object", firstName: "text", lastName: "text", detail: "text", headerHeight: "int", showsPicker: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Acme.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <ImagePicker image={dto.photo} onPick={delegate.photoPicked} placeholder="profile" height={112}
      addCaption={{key: "Acme.PhotoAdd"}} photoCaption={{key: "Acme.PhotoPhoto"}}
      sources={{camera: {key: "Acme.TakePhoto"}, library: {key: "Acme.ChooseFromGallery"}}}
      when={dto.showsPicker}>
      <TextInput id="first" value={dto.firstName} placeholder={{key: "Acme.FirstNamePlaceholder"}}
        onChangeText={delegate.setFirstName} returns="next" maxLength={64} />
      <TextInput id="last" value={dto.lastName} placeholder={{key: "Acme.LastNamePlaceholder"}}
        onChangeText={delegate.setLastName} />
    </ImagePicker>
    <Section header={{key: "Acme.Phones"}}>
      <Cell title={dto.detail} onPress={delegate.openDetail} />
    </Section>
  </Screen>
);
