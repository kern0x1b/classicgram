import type { ScreenContract } from "uigen";
import { Screen, Section, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {headline: "text", body: "text"},
  save: {bridge: "saveNote", args: ["headline", "body"],
    success: {pop: true}, failure: {toast: {key: "Toast.CouldNotSaveNote"}}},
};

export default (
  <Screen title={{key: "TextField.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <TextInput value={dto.headline} placeholder={{key: "TextField.HeadlinePlaceholder"}} onChangeText={delegate.setHeadline} maxLength={96} returns="next" fill />
      <TextInput value={dto.body} placeholder={{key: "TextField.BodyPlaceholder"}} onChangeText={delegate.setBody} multiline fill />
    </Section>
  </Screen>
);
