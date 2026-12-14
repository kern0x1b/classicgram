import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    suggestionRows: {list: "item"},
    accountRows: {list: "item"},
    showsSuggestions: "bool",
    showsLogout: "bool",
    showsStories: "bool",
    displayName: "text",
    connectionStatus: "text",
    profileAvatar: "object",
    proxyDetail: "text",
    premiumSummary: "text",
    versionFooter: "text",
    footerView: "object"
  },
  item: {key: "text", title: "text", subtitle: "text", userId: "int64", current: "bool", unread: "int", removable: "bool", isAccount: "bool", isLink: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    showsSuggestions: {bridge: "showsSuggestions", args: []},
    showsLogout: {bridge: "showsLogout", args: []},
    showsStories: {bridge: "showsStories", args: []},
    displayName: {bridge: "displayName", args: []},
    connectionStatus: {bridge: "connectionStatus", args: []},
    profileAvatar: {bridge: "profileAvatar", args: []},
    proxyDetail: {bridge: "proxyDetail", args: []},
    premiumSummary: {bridge: "premiumSummary", args: []},
    versionFooter: {bridge: "versionFooter", args: []},
    footerView: {bridge: "footerView", args: []}
  },
  lists: {
    suggestionRows: {
      model: "NSDictionary", access: "dictionary", imports: ["TGRootFields.h"],
      fields: {
        key: {from: "key", via: "TGRootKey"}, title: {from: "title", via: "TGRootTitle"}, subtitle: {from: "subtitle", via: "TGRootSubtitle"},
        userId: {from: "userId", via: "TGRootInt64"}, current: {from: "current", via: "TGRootBool"},
        unread: {from: "unread", via: "TGRootInt"}, removable: {from: "removable", via: "TGRootBool"},
        isAccount: {from: "isAccount", via: "TGRootBool"}, isLink: {from: "isLink", via: "TGRootBool"}
      }
    },
    accountRows: {
      model: "NSDictionary", access: "dictionary", imports: ["TGRootFields.h"],
      fields: {
        key: {from: "key", via: "TGRootKey"}, title: {from: "title", via: "TGRootTitle"}, subtitle: {from: "subtitle", via: "TGRootSubtitle"},
        userId: {from: "userId", via: "TGRootInt64"}, current: {from: "current", via: "TGRootBool"},
        unread: {from: "unread", via: "TGRootInt"}, removable: {from: "removable", via: "TGRootBool"},
        isAccount: {from: "isAccount", via: "TGRootBool"}, isLink: {from: "isLink", via: "TGRootBool"}
      }
    }
  }
};

export default (
  <Screen title={{key: "Settings.Title"}} tableStyle="grouped" fidelity="settings_grouped" editable={true}
    tableHeader={{type: "TGTableProfileHeaderData", factory: "dataWithName:status:avatar:", args: [dto.displayName, dto.connectionStatus, dto.profileAvatar], height: 86}}
    tableFooter={{type: "TGTableHostedViewData", factory: "dataWithView:height:", args: [dto.footerView, 60], height: 60}}>
    <Section id="suggestions" when={dto.showsSuggestions}>
      <FlatList data={dto.suggestionRows} keyExtractor="key">
        <Cell title={item.title} subtitle={item.subtitle} detailLines={2} onPress={{select: true}} onDismiss={{dismiss: true}} />
      </FlatList>
    </Section>
    <Section id="photo" editingHeaderGap={18}>
      <Cell id="photo" title={{key: "Settings.SetProfilePhoto"}} onPress={delegate.changeProfilePhoto} />
    </Section>
    <Section id="accounts">
      <FlatList data={dto.accountRows} keyExtractor="key">
        <Cell when={item.isAccount} title={item.title} subtitle={item.subtitle} accessory="avatar" userId={item.userId}
          value={item.current} badge={item.unread} removable={item.removable} removeTitle={{key: "Settings.Logout"}}
          onRemove={{remove: true}} onPress={{select: true}} />
        <Cell when={item.isLink} title={{key: "Settings.AddAccount"}} accessory="link" tone="accent" onPress={delegate.addAccount} />
      </FlatList>
    </Section>
    <Section id="profile">
      <Cell id="my_profile" title={{key: "Settings.MyProfile"}} accessory="disclosure" onPress={delegate.openMyProfile} />
      <Cell id="my_account" title={{key: "Settings.MyAccount"}} accessory="disclosure" onPress={delegate.openMyAccount} />
    </Section>
    <Section id="proxy">
      <Cell id="proxy" title={{key: "SocksProxySetup.Title"}} detail={dto.proxyDetail} accessory="disclosure" onPress={delegate.openProxy} />
    </Section>
    <Section id="shortcuts">
      <Cell id="saved_messages" title={{key: "Settings.SavedMessages"}} accessory="disclosure" onPress={delegate.openSavedMessages} />
      <Cell id="message_tags" title={{key: "Premium.MessageTags"}} accessory="disclosure" onPress={delegate.openMessageTags} />
      <Cell id="recent_calls" title={{key: "CallSettings.RecentCalls"}} accessory="disclosure" onPress={delegate.openRecentCalls} />
      <Cell id="devices" title={{key: "Settings.Devices"}} accessory="disclosure" onPress={delegate.openDevices} />
      <Cell id="chat_folders" title={{key: "Settings.ChatFolders"}} accessory="disclosure" onPress={delegate.openChatFolders} />
      <Cell id="my_stories" title={{key: "Settings.MyStories"}} accessory="disclosure" when={dto.showsStories} onPress={delegate.openMyStories} />
    </Section>
    <Section id="advanced">
      <Cell id="notifications" title={{key: "Settings.NotificationsAndSounds"}} accessory="disclosure" onPress={delegate.openNotifications} />
      <Cell id="privacy" title={{key: "Settings.PrivacySettings"}} accessory="disclosure" onPress={delegate.openPrivacy} />
      <Cell id="data" title={{key: "Settings.ChatSettings"}} accessory="disclosure" onPress={delegate.openData} />
      <Cell id="appearance" title={{key: "Settings.Appearance"}} accessory="disclosure" onPress={delegate.openAppearance} />
      <Cell id="language" title={{key: "Settings.AppLanguage"}} accessory="disclosure" onPress={delegate.openAppLanguage} />
    </Section>
    <Section id="payment">
      <Cell id="premium" title={{key: "Settings.Premium"}} detail={dto.premiumSummary} accessory="disclosure" onPress={delegate.openPremium} />
      <Cell id="stars" title={{key: "Stars.Intro.Title"}} accessory="disclosure" onPress={delegate.openStars} />
    </Section>
    <Section id="extra">
      <Cell id="verify_accounts" title={{key: "PeerInfo.VerifyAccounts"}} accessory="disclosure" onPress={delegate.openVerifiedAccounts} />
      <Cell id="public_posts" title={{key: "DialogList.SearchSectionPublicPosts"}} accessory="disclosure" onPress={delegate.openPublicPostSearch} />
    </Section>
    <Section id="help" footer={dto.versionFooter}>
      <Cell id="support" title={{key: "Settings.Support"}} accessory="disclosure" onPress={delegate.openSupport} />
      <Cell id="faq" title={{key: "Settings.FAQ"}} accessory="disclosure" onPress={delegate.openFAQ} />
      <Cell id="privacy_policy" title={{key: "Permissions.PrivacyPolicy"}} accessory="disclosure" onPress={delegate.openPrivacyPolicy} />
    </Section>
    <Section id="logout" when={dto.showsLogout}>
      <Cell id="logout" title={{key: "Settings.Logout"}} destructive={true} onPress={delegate.confirmLogout} />
    </Section>
  </Screen>
);
