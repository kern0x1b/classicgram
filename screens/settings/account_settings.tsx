import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    nameText: "text",
    phoneText: "text",
    usernameText: "text",
    publicLinkText: "text",
    photosText: "text",
    birthdayText: "text",
    personalChannelText: "text",
    colourText: "text",
    emojiStatusText: "text",
  },
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Settings.MyAccount"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section id="identity" footer={{key: "Settings.PublicLinkFooter"}}>
      <Cell id="name" title={{key: "Contacts.SortByName"}} detail={dto.nameText} onPress={delegate.nameTapped} />
      <Cell id="phone" title={{key: "Contacts.PhoneNumber"}} detail={dto.phoneText} onPress={delegate.phoneTapped} />
      <Cell id="username" title={{key: "Username.Title"}} detail={dto.usernameText} onPress={delegate.usernameTapped} />
      <Cell id="public_link" title={{key: "GroupInfo.PublicLink"}} detail={dto.publicLinkText} onPress={delegate.publicLinkTapped} />
    </Section>
    <Section id="profile" header={{key: "Settings.ProfileHeader"}}>
      <Cell id="photos" title={{key: "Settings.ProfilePhotos"}} detail={dto.photosText} onPress={delegate.photosTapped} />
      <Cell id="birthday" title={{key: "Settings.Birthday"}} detail={dto.birthdayText} onPress={delegate.birthdayTapped} />
      <Cell id="personal_channel" title={{key: "Settings.PersonalChannelItem"}} detail={dto.personalChannelText} onPress={delegate.personalChannelTapped} />
      <Cell id="colour" title={{key: "NameColor.Title.Account"}} accessory="disclosure" detail={dto.colourText} onPress={delegate.colourTapped} />
      <Cell id="emoji_status" title={{key: "Premium.EmojiStatus"}} accessory="disclosure" detail={dto.emojiStatusText} onPress={delegate.emojiStatusTapped} />
      <Cell id="profile_music" title={{key: "Attachment.ProfileMusic"}} accessory="disclosure" onPress={delegate.profileMusicTapped} />
    </Section>
    <Section id="email" header={{key: "CheckoutInfo.ReceiverInfoEmail"}} footer={{key: "Settings.LoginEmailFooter"}}>
      <Cell id="login_email" title={{key: "PrivacySettings.LoginEmail"}} onPress={delegate.loginEmailTapped} />
      <Cell id="verify_email" title={{key: "LoginEmail.Title"}} onPress={delegate.verifyEmailTapped} />
    </Section>
  </Screen>
);
