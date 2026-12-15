import type { ScreenContract } from "uigen";
import { Screen, Section, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {linkName: "text", linkText: "text", saveEnabled: "bool", textFooter: "text", formFailed: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    saveEnabled: {bridge: "saveEnabled", args: []},
    textFooter: {bridge: "textFooter", args: []},
    formFailed: {bridge: "formFailed", args: []},
  },
};

export default (
  <Screen title={{key: "Business.Links.EditLinkTitle"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Save"}, onPress: delegate.save, enabled: dto.saveEnabled}}>
    <Section>
      <TextInput value={dto.linkName} title={{key: "Business.Links.LinkNameTitle"}} onChangeText={delegate.setLinkName} />
    </Section>
    <Section footer={dto.textFooter} footerNegative={dto.formFailed}>
      <TextInput multiline value={dto.linkText} placeholder={{key: "Chat.Placeholder.BusinessLinkPreset"}} onChangeText={delegate.setLinkText} />
    </Section>
  </Screen>
);
