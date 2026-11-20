import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    rows: {list: "item"}, passcodeText: "text", twoStepText: "text", loginEmailText: "text",
    autoDeleteSeconds: "int", accountTtlDays: "int",
  },
  item: {
    identifier: "text", title: "text", detail: "text", setting: "text", current: "int",
    on: "bool", enabled: "bool", isRule: "bool", isNewChats: "bool", isReadDate: "bool",
    isCloseFriends: "bool", isHiddenStories: "bool", isSensitive: "bool",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    passcodeText: {bridge: "passcodeText", args: []},
    twoStepText: {bridge: "twoStepText", args: []},
    loginEmailText: {bridge: "loginEmailText", args: []},
    autoDeleteSeconds: {bridge: "autoDeleteSeconds", args: []},
    accountTtlDays: {bridge: "accountTtlDays", args: []},
  },
  list: {items: "rows", model: "TGPrivacyRowModel", access: "object", imports: ["TGPrivacyRowModel.h"],
    fields: {
      identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, setting: {from: "setting"},
      current: {from: "current"}, on: {from: "on"}, enabled: {from: "enabled"},
      isRule: {from: "isRule"}, isNewChats: {from: "isNewChats"}, isReadDate: {from: "isReadDate"},
      isCloseFriends: {from: "isCloseFriends"}, isHiddenStories: {from: "isHiddenStories"}, isSensitive: {from: "isSensitive"},
    }},
};

export default (
  <Screen title={{key: "Settings.PrivacySettings"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "Privacy.SecuritySectionFooter"}}>
      <Cell title={{key: "Settings.BlockedUsers"}} accessory="disclosure" onPress={delegate.openBlockedUsers} />
      <Cell title={{key: "AuthSessions.LoggedInWithTelegram"}} accessory="disclosure" onPress={delegate.openConnectedWebsites} />
      <Cell title={{key: "PrivacySettings.Passcode"}} detail={dto.passcodeText} accessory="disclosure" onPress={delegate.openPasscode} />
      <Cell title={{key: "PrivacySettings.TwoStepAuth"}} detail={dto.twoStepText} accessory="disclosure" onPress={delegate.openTwoStep} />
      <Cell title={{key: "PeerInfo.AutoremoveMessages"}} accessory="choice" current={dto.autoDeleteSeconds} options={[{title: {key: "Autoremove.OptionOff"}, value: 0}, {title: {key: "Privacy.AutoDelete.OneDay"}, value: 86400}, {title: {key: "Privacy.AutoDelete.OneWeek"}, value: 604800}, {title: {key: "Privacy.AutoDelete.OneMonth"}, value: 2678400}]} onChoose={delegate.chooseAutoDelete} />
    </Section>
    <Section footer={{key: "PrivacySettings.LoginEmailSetupInfo"}}>
      <Cell title={{key: "PrivacySettings.LoginEmail"}} detail={dto.loginEmailText} accessory="disclosure" onPress={delegate.startLoginEmail} />
    </Section>
    <Section header={{key: "PrivacySettings.PrivacyTitle"}} footer={{key: "Privacy.WhoMaySeeAndReachYou"}}>
      <FlatList data={dto.rows} keyExtractor="identifier">
        <Cell when={item.isRule} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isNewChats} title={item.title} detail={item.detail} accessory="choice" current={item.current}
          options={[{title: {key: "PrivacySettings.LastSeenEverybody"}, value: 1}, {title: {key: "PrivacySettings.LastSeenContacts"}, value: 0}]}
          onChoose={delegate.applyNewChatsFromEverybody} enabled={item.enabled} />
        <Cell when={item.isReadDate} title={item.title} accessory="switch" value={item.on} enabled={item.enabled} onValueChange={delegate.applyReadDateShown} />
        <Cell when={item.isCloseFriends} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isHiddenStories} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.isSensitive} title={item.title} accessory="switch" value={item.on} enabled={item.enabled} onValueChange={delegate.setSensitiveContent} />
      </FlatList>
    </Section>
    <Section footer={{key: "PrivacySettings.DeleteAccountHelp"}}>
      <Cell title={{key: "PrivacySettings.DeleteAccountIfAwayFor"}} accessory="choice" current={dto.accountTtlDays} options={[{title: {key: "Privacy.AutoDelete.OneMonth"}, value: 30}, {title: {key: "Privacy.AccountTtl.ThreeMonths"}, value: 90}, {title: {key: "Privacy.AccountTtl.SixMonths"}, value: 180}, {title: {key: "Privacy.AccountTtl.OneYear"}, value: 365}]} onChoose={delegate.chooseAccountTtl} />
      <Cell title={{key: "DeleteAccount.DeleteNowTitle"}} destructive onPress={delegate.confirmAccountDeletion} />
    </Section>
  </Screen>
);
