import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {closeFriendsText: "text", exceptionCountText: "text", hiddenCountText: "text", preloadOnMobile: "bool", preloadOnWifi: "bool", reactionSourceTitle: "text"},
  load: {bridge: "loadWithCompletion"},
};

export default (
  <Screen title={{key: "Stories.StorySettings"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "Notification.Exceptions.StoriesHeader"}}>
      <Cell id="reaction_source" title={{key: "PeerInfo.AllowedReactions.Title"}} accessory="disclosure" detail={dto.reactionSourceTitle} onPress={delegate.askReactionSource} />
      <Cell title={{key: "Notifications.MessageNotificationsExceptions"}} accessory="disclosure" detail={dto.exceptionCountText} onPress={delegate.openExceptions} />
    </Section>
    <Section header={{key: "Stories.PreloadStories"}} footer={{key: "Stories.PreloadStoriesFooter"}}>
      <Cell title={{key: "NetworkUsageSettings.Cellular"}} accessory="switch" value={dto.preloadOnMobile} onValueChange={{request: {call: delegate.setPreloadOnMobile, onFailure: ["reload"]}}} />
      <Cell title={{key: "NetworkUsageSettings.Wifi"}} accessory="switch" value={dto.preloadOnWifi} onValueChange={{request: {call: delegate.setPreloadOnWifi, onFailure: ["reload"]}}} />
    </Section>
    <Section header={{key: "PrivacySettings.PrivacyTitle"}}>
      <Cell id="close_friends" title={{key: "PrivacySettings.LastSeenCloseFriends"}} accessory="disclosure" detail={dto.closeFriendsText} onPress={delegate.editCloseFriends} />
      <Cell title={{key: "Story.Privacy.ExcludedPeople"}} accessory="disclosure" detail={dto.hiddenCountText} onPress={delegate.openHiddenPosters} />
    </Section>
  </Screen>
);
