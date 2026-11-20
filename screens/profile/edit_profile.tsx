import type { ScreenContract } from "uigen";
import { Screen, Section, TextInput, Component } from "uigen";

export const contract: ScreenContract = {
  content: {firstName: "text", lastName: "text", username: "text", bio: "text", bioLengthMax: "int", usernameHintText: "text", usernameHintColour: "object"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Settings.MyProfile"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Conversation.LinkDialogSave"}, onPress: delegate.save, enabled: dto.canSave, bold: true}}>
    <Section id="name">
      <TextInput id="first" value={dto.firstName} placeholder={{key: "Login.InfoFirstNamePlaceholder"}} onChangeText={delegate.setFirstName} maxLength={64} returns="next" />
      <TextInput id="last" value={dto.lastName} placeholder={{key: "Login.InfoLastNamePlaceholder"}} onChangeText={delegate.setLastName} maxLength={64} returns="next" />
    </Section>
    <Section id="username" footer={{key: "EditProfile.UsernameFooter"}}>
      <TextInput id="username" value={dto.username} placeholder={{key: "Profile.LabelUsername"}} onChangeText={delegate.setUsername} maxLength={32} returns="next" sanitize="username" debounce={0.5} onDebounce={delegate.checkTypedUsername} />
      <Component id="username.hint" data={{type: "TGEditProfileHintData", factory: "dataWithText:colour:", args: [dto.usernameHintText, dto.usernameHintColour]}} height={26} />
    </Section>
    <Section id="bio" footer={{key: "EditProfile.BioFooter"}}>
      <TextInput id="bio" value={dto.bio} placeholder={{key: "Settings.About.PrivacyHelpEmpty"}} onChangeText={delegate.setBio} maxLength={dto.bioLengthMax} />
    </Section>
  </Screen>
);
