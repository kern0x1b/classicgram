import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {titleText: "text", messageText: "text", sticker: "object", hasSticker: "bool", stickerText: "text"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadBusinessSettings"}}},
  save: {bridge: "saveStartPage", args: ["titleText", "messageText", "sticker"],
    success: {pop: true, toast: {key: "Toast.StartPageSaved"}}, failure: {toast: {key: "Toast.CouldNotSaveStartPage"}}},
  derived: {hasSticker: {bridge: "hasSticker", args: ["sticker"]}, stickerText: {bridge: "stickerText", args: ["sticker"]}},
  targets: {StickerPicker: {class: "TGBusinessStartPageStickerPickerViewController", init: [], params: [], result: {selector: "onPicked", args: ["sticker"]}}},
};

export default (
  <Screen title={{key: "Business.Intro.Title"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Save"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section header={{key: "Business.Intro.IntroTitlePlaceholder"}}>
      <TextInput value={dto.titleText} placeholder={{key: "Business.Intro.IntroTitlePlaceholder"}} onChangeText={delegate.setTitleText} maxLength={32} returns="next" fill />
    </Section>
    <Section header={{key: "Conversation.InputTextPlaceholder"}} footer={{key: "Business.IntroInfo"}}>
      <TextInput value={dto.messageText} placeholder={{key: "Business.Intro.IntroTextPlaceholder"}} onChangeText={delegate.setMessageText} maxLength={70} fill />
    </Section>
    <Section>
      <Cell title={{key: "Message.Sticker"}} accessory="disclosure" detail={dto.stickerText} onPress={{navigate: {to: "StickerPicker", onResult: delegate.pickedSticker}}} />
    </Section>
    <Section when={dto.hasSticker}>
      <Cell title={{key: "Business.Intro.RemoveSticker"}} destructive onPress={delegate.removeSticker} />
    </Section>
  </Screen>
);
