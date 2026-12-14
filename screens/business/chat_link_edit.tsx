import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {linkName: "text", nameMessage: "text", nameDetail: "text", bodyText: "text", canSave: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    linkName: {bridge: "linkName", args: []},
    nameMessage: {bridge: "nameMessage", args: []},
    nameDetail: {bridge: "nameDetail", args: []},
    bodyText: {bridge: "bodyText", args: []},
    canSave: {bridge: "canSave", args: []},
  },
};

export default (
  <Screen title={{key: "Business.Links.EditLinkTitle"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Save"}, onPress: delegate.save, enabled: dto.canSave}}>
    <Section footer={{key: "Business.Links.PreviewText"}}>
      <Cell title={{key: "Business.Links.LinkNameTitle"}} detail={dto.nameDetail} accessory="disclosure"
        onPress={{request: {call: delegate.setLinkName, onSuccess: ["reload"],
          prompt: {title: {key: "Business.Links.LinkNameTitle"}, message: dto.nameMessage, button: {key: "Common.Save"}, initial: dto.linkName}}}} />
    </Section>
    <Section>
      <TextInput multiline value={dto.bodyText} placeholder={{key: "Chat.Placeholder.BusinessLinkPreset"}}
        onChangeText={delegate.bodyChanged} />
    </Section>
  </Screen>
);
