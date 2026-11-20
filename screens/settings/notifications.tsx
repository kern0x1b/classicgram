import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    privateRows: {list: "item"}, groupRows: {list: "item"}, channelRows: {list: "item"},
    reactionRows: {list: "item"}, storiesRows: {list: "item"}, contactRows: {list: "item"},
    soundRows: {list: "item"}, badgeRows: {list: "item"}, inAppRows: {list: "item"},
  },
  item: {rowId: "text", title: "text", detail: "text", value: "bool", isSwitch: "bool",
    isDisclosure: "bool", isSource: "bool", isPoll: "bool", choiceCurrent: "int"},
  load: {bridge: "loadWithCompletion"},
  lists: {
    privateRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    groupRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    channelRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    reactionRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    storiesRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    contactRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    soundRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    badgeRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
    inAppRows: {model: "NSDictionary", access: "dictionary", imports: ["TGNotificationsFields.h"],
      fields: {rowId: {from: "id", via: "TGNotificationsIdentifier"}, title: {from: "title", via: "TGNotificationsText"},
        detail: {from: "detail", via: "TGNotificationsText"}, value: {from: "value", via: "TGNotificationsBool"},
        isSwitch: {from: "isSwitch", via: "TGNotificationsBool"}, isDisclosure: {from: "isDisclosure", via: "TGNotificationsBool"},
        isSource: {from: "isSource", via: "TGNotificationsBool"}, isPoll: {from: "isPoll", via: "TGNotificationsBool"},
        choiceCurrent: {from: "choiceCurrent", via: "TGNotificationsInt"}}},
  },
};

export default (
  <Screen title={{key: "Notifications.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section id="private" header={{key: "Notifications.MessageNotifications"}}>
      <FlatList data={dto.privateRows} keyExtractor="rowId">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="groups" header={{key: "Notifications.GroupNotifications"}}>
      <FlatList data={dto.groupRows} keyExtractor="rowId">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="channels" header={{key: "Notifications.ChannelNotifications"}}>
      <FlatList data={dto.channelRows} keyExtractor="rowId">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="reactions" header={{key: "Notifications.Reactions.Title"}} footer={{key: "Notifications.ReactionsSectionFooter"}}>
      <FlatList data={dto.reactionRows} keyExtractor="rowId">
        <Cell when={item.isSource} title={item.title} accessory="choice" current={item.choiceCurrent}
          sheetTitle={{key: "Notifications.Reactions.SheetTitleMessages"}}
          options={[{title: {key: "PrivacySettings.LastSeenEverybody"}, value: 0},
            {title: {key: "PrivacySettings.LastSeenContacts"}, value: 1},
            {title: {key: "PrivacySettings.LastSeenNobody"}, value: 2}]}
          onChoose={delegate.setReactionSource} />
        <Cell when={item.isPoll} title={item.title} accessory="choice" current={item.choiceCurrent}
          sheetTitle={{key: "Settings.NotifyAboutPollVotesFrom"}}
          options={[{title: {key: "PrivacySettings.LastSeenEverybody"}, value: 0},
            {title: {key: "PrivacySettings.LastSeenContacts"}, value: 1},
            {title: {key: "PrivacySettings.LastSeenNobody"}, value: 2}]}
          onChoose={delegate.setPollVoteSource} />
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section id="stories" header={{key: "Notifications.StoriesTitle"}}>
      <FlatList data={dto.storiesRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="contacts" header={{key: "Contacts.Title"}} footer={{key: "Notifications.ContactsSectionFooter"}}>
      <FlatList data={dto.contactRows} keyExtractor="rowId">
        <Cell title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section id="sounds" header={{key: "Notifications.SoundsSection"}} footer={{key: "Notifications.SoundsSectionFooter"}}>
      <FlatList data={dto.soundRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="badge" header={{key: "Notifications.Badge"}} footer={{key: "Notifications.BadgeSectionFooter"}}>
      <FlatList data={dto.badgeRows} keyExtractor="rowId">
        <Cell title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section id="in_app" header={{key: "Notifications.InAppNotifications"}} footer={{key: "Notifications.InAppSectionFooter"}}>
      <FlatList data={dto.inAppRows} keyExtractor="rowId">
        <Cell title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section id="reset" footer={{key: "Notifications.ResetSectionFooter"}}>
      <Cell id="reset" title={{key: "Notifications.ResetAllNotifications"}} destructive
        onPress={{request: {call: delegate.resetAllNotifications, onSuccess: ["reload"],
          confirm: {title: {key: "Notifications.ResetAllNotifications"},
            message: {key: "Notifications.ResetAllNotificationsText"},
            button: {key: "Notifications.Reset"}}}}} />
    </Section>
  </Screen>
);
