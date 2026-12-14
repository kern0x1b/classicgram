import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {previewImage: "object", caption: "text", showsChat: "bool", chatTitle: "text",
    showsPrivacy: "bool", privacyDetail: "text", showsPrivacyExceptions: "bool", privacyExceptDetail: "text",
    periodDetail: "text", periodFooter: "text", areasDetail: "text", areasFooter: "text",
    pageFooter: "text", toProfile: "bool"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Notification.LockScreenStoryPlaceholder"}} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPressed}}
    rightItem={{title: {key: "Stars.Transaction.Reaction.Post"}, onPress: delegate.postPressed, bold: false}}>
    <Section headerSlot={{type: "TGTableStoryPreviewData", factory: "dataWithPreview:", args: [dto.previewImage], height: 148}}>
      <TextInput value={dto.caption} placeholder={{key: "MediaPicker.AddCaption"}} onChangeText={delegate.changeCaption} />
    </Section>
    <Section when={dto.showsChat}>
      <Cell id="change_chat" title={{key: "Story.Privacy.PostStoryAs"}} detail={dto.chatTitle} accessory="disclosure" onPress={delegate.changeChat} />
    </Section>
    <Section when={dto.showsPrivacy}>
      <Cell id="privacy" title={{key: "Story.Context.Privacy"}} detail={dto.privacyDetail} accessory="disclosure" onPress={delegate.changePrivacy} />
      <Cell id="hide_from" when={dto.showsPrivacyExceptions} title={{key: "Story.Privacy.HideFrom"}} detail={dto.privacyExceptDetail} accessory="disclosure" onPress={delegate.changePrivacyExceptions} />
    </Section>
    <Section footer={dto.periodFooter}>
      <Cell id="period" title={{key: "Stories.ExpiresIn"}} detail={dto.periodDetail} accessory="disclosure" onPress={delegate.changePeriod} />
    </Section>
    <Section footer={dto.areasFooter}>
      <Cell title={{key: "Story.Areas.Title"}} detail={dto.areasDetail} accessory="disclosure" onPress={delegate.editAreas} />
    </Section>
    <Section footer={dto.pageFooter}>
      <Cell title={{key: "Story.Privacy.KeepOnMyPage"}} accessory="switch" value={dto.toProfile} onValueChange={delegate.changeToProfile} />
    </Section>
  </Screen>
);
