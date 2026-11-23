import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, AvatarPicker, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {photo: "object", firstName: "text", lastName: "text", detail: "text", headerHeight: "int", showsPicker: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "NewContact.Title"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <AvatarPicker image={dto.photo} onPick={delegate.photoPicked} placeholder="profile" height={112}
      addCaption={{key: "NewContact.PhotoAdd"}} photoCaption={{key: "NewContact.PhotoPhoto"}}
      sources={{camera: {key: "Common.TakePhoto"}, library: {key: "Media.ChooseFromGallery"}}}
      when={dto.showsPicker}>
      <TextInput id="first" value={dto.firstName} placeholder={{key: "Login.InfoFirstNamePlaceholder"}}
        onChangeText={delegate.setFirstName} returns="next" maxLength={64} />
      <TextInput id="last" value={dto.lastName} placeholder={{key: "Login.InfoLastNamePlaceholder"}}
        onChangeText={delegate.setLastName} />
    </AvatarPicker>
    <Section header={{key: "NewContact.Phones"}}>
      <Cell title={dto.detail} onPress={delegate.openDetail} />
    </Section>
  </Screen>
);
