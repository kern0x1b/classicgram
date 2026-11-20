import type { ScreenContract } from "uigen";
import { Screen, Section, TextInput, Component } from "uigen";

export const contract: ScreenContract = {
  content: {firstName: "text", lastName: "text", username: "text", bio: "text", bioLengthMax: "int", usernameHintText: "text", usernameHintColour: "object"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Settings.MyProfile"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Conversation.LinkDialogSave"}, onPress: delegate.save, enabled: dto.canSave, bold: true}}>
    <Section>
      <TextInput value={dto.firstName} placeholder={{key: "Login.InfoFirstNamePlaceholder"}} onChangeText={delegate.setFirstName} maxLength={64} returns="next" fill />
      <TextInput value={dto.lastName} placeholder={{key: "Login.InfoLastNamePlaceholder"}} onChangeText={delegate.setLastName} maxLength={64} returns="next" fill />
    </Section>
    <Section footer={{key: "EditProfile.UsernameFooter"}}>
      <TextInput value={dto.username} placeholder={{key: "Profile.LabelUsername"}} onChangeText={delegate.setUsername} maxLength={32} returns="next" fill sanitize="username" debounce={0.5} onDebounce={delegate.checkTypedUsername} />
      <Component data={{type: "TGEditProfileHintData", factory: "dataWithText:colour:", args: [dto.usernameHintText, dto.usernameHintColour]}} height={26} />
    </Section>
    <Section footer={{key: "EditProfile.BioFooter"}}>
      <TextInput value={dto.bio} placeholder={{key: "Settings.About.PrivacyHelpEmpty"}} onChangeText={delegate.setBio} maxLength={dto.bioLengthMax} fill />
    </Section>
  </Screen>
);
