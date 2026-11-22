import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component, ProfileHeader, PhotoViewer } from "uigen";

export const contract: ScreenContract = {
  content: {details: {list: "item"}, actions: {list: "item"}, manage: {list: "item"}, members: {list: "item"}, photos: {list: "item"},
    isPlain: "bool", pageTitle: "text",
    headerTitle: "text", headerStatus: "text", headerStatusDate: "int64", headerBadge: "text", headerBadgeTone: "text",
    headerBadgeImage: "object", headerBadgeAnimation: "object", headerVariantIsGroup: "bool",
    headerUserId: "int64", headerChatId: "int64", headerIsChat: "bool", headerHeight: "int",
    showsStory: "bool", showsPersonal: "bool", showsManage: "bool", showsMembers: "bool", showsDelete: "bool",
    storyData: "object", personalTitle: "text", notificationsVisible: "bool", notificationsOn: "bool",
    sharedDetail: "text", sharedBusy: "bool",
    storyHeader: "int", storyFooter: "double", detailsHeader: "int", detailsFooter: "double",
    actionsHeader: "int", actionsFooter: "double", personalHeader: "int", personalFooter: "double",
    manageHeader: "int", manageFooter: "double", membersHeader: "int", membersFooter: "double",
    mediaHeader: "int", mediaFooter: "double", deleteHeader: "int", deleteFooter: "double"},
  item: {key: "text", title: "text", detail: "text", on: "bool", height: "int", selectable: "bool", plainDetail: "bool",
    detailData: "object", buttonsData: "object", userId: "int64", hasUser: "bool", noUser: "bool", isSwitch: "bool", isDisclosure: "bool",
    image: "object", needsDownload: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    isPlain: {bridge: "isPlain", args: []}, pageTitle: {bridge: "pageTitle", args: []},
    headerTitle: {bridge: "headerTitle", args: []}, headerStatus: {bridge: "headerStatus", args: []},
    headerStatusDate: {bridge: "headerStatusDate", args: []},
    headerBadge: {bridge: "headerBadge", args: []}, headerBadgeTone: {bridge: "headerBadgeTone", args: []},
    headerBadgeImage: {bridge: "headerBadgeImage", args: []}, headerBadgeAnimation: {bridge: "headerBadgeAnimation", args: []},
    headerVariantIsGroup: {bridge: "headerVariantIsGroup", args: []}, headerUserId: {bridge: "headerUserId", args: []},
    headerChatId: {bridge: "headerChatId", args: []}, headerIsChat: {bridge: "headerIsChat", args: []},
    headerHeight: {bridge: "headerHeight", args: []},
    showsStory: {bridge: "showsStory", args: []}, showsPersonal: {bridge: "showsPersonal", args: []},
    showsManage: {bridge: "showsManage", args: []}, showsMembers: {bridge: "showsMembers", args: []},
    showsDelete: {bridge: "showsDelete", args: []}, storyData: {bridge: "storyData", args: []},
    personalTitle: {bridge: "personalTitle", args: []}, notificationsVisible: {bridge: "notificationsVisible", args: []},
    notificationsOn: {bridge: "notificationsOn", args: []}, sharedDetail: {bridge: "sharedDetail", args: []},
    sharedBusy: {bridge: "sharedBusy", args: []},
    storyHeader: {bridge: "storyHeader", args: []}, storyFooter: {bridge: "storyFooter", args: []},
    detailsHeader: {bridge: "detailsHeader", args: []}, detailsFooter: {bridge: "detailsFooter", args: []},
    actionsHeader: {bridge: "actionsHeader", args: []}, actionsFooter: {bridge: "actionsFooter", args: []},
    personalHeader: {bridge: "personalHeader", args: []}, personalFooter: {bridge: "personalFooter", args: []},
    manageHeader: {bridge: "manageHeader", args: []}, manageFooter: {bridge: "manageFooter", args: []},
    membersHeader: {bridge: "membersHeader", args: []}, membersFooter: {bridge: "membersFooter", args: []},
    mediaHeader: {bridge: "mediaHeader", args: []}, mediaFooter: {bridge: "mediaFooter", args: []},
    deleteHeader: {bridge: "deleteHeader", args: []}, deleteFooter: {bridge: "deleteFooter", args: []},
  },
  lists: {
    details: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileFields.h"],
      fields: {key: {from: "key", via: "TGProfileText"}, title: {from: "title", via: "TGProfileText"},
        detail: {from: "detail", via: "TGProfileText"}, on: {from: "on", via: "TGProfileBool"},
        height: {from: "height", via: "TGProfileInt"}, selectable: {from: "selectable", via: "TGProfileBool"},
        plainDetail: {from: "selectable", via: "TGProfileNotBool"}, detailData: {from: "detailData", via: "TGProfileObject"},
        buttonsData: {from: "buttonsData", via: "TGProfileObject"}, userId: {from: "userId", via: "TGProfileInt64"},
        hasUser: {from: "hasUser", via: "TGProfileBool"}, noUser: {from: "hasUser", via: "TGProfileNotBool"},
        isSwitch: {from: "isSwitch", via: "TGProfileBool"}, isDisclosure: {from: "isSwitch", via: "TGProfileNotBool"},
        image: {from: "image", via: "TGProfileObject"}, needsDownload: {from: "needsDownload", via: "TGProfileBool"}}},
    actions: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileFields.h"],
      fields: {key: {from: "key", via: "TGProfileText"}, title: {from: "title", via: "TGProfileText"},
        detail: {from: "detail", via: "TGProfileText"}, on: {from: "on", via: "TGProfileBool"},
        height: {from: "height", via: "TGProfileInt"}, selectable: {from: "selectable", via: "TGProfileBool"},
        plainDetail: {from: "selectable", via: "TGProfileNotBool"}, detailData: {from: "detailData", via: "TGProfileObject"},
        buttonsData: {from: "buttonsData", via: "TGProfileObject"}, userId: {from: "userId", via: "TGProfileInt64"},
        hasUser: {from: "hasUser", via: "TGProfileBool"}, noUser: {from: "hasUser", via: "TGProfileNotBool"},
        isSwitch: {from: "isSwitch", via: "TGProfileBool"}, isDisclosure: {from: "isSwitch", via: "TGProfileNotBool"},
        image: {from: "image", via: "TGProfileObject"}, needsDownload: {from: "needsDownload", via: "TGProfileBool"}}},
    manage: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileFields.h"],
      fields: {key: {from: "key", via: "TGProfileText"}, title: {from: "title", via: "TGProfileText"},
        detail: {from: "detail", via: "TGProfileText"}, on: {from: "on", via: "TGProfileBool"},
        height: {from: "height", via: "TGProfileInt"}, selectable: {from: "selectable", via: "TGProfileBool"},
        plainDetail: {from: "selectable", via: "TGProfileNotBool"}, detailData: {from: "detailData", via: "TGProfileObject"},
        buttonsData: {from: "buttonsData", via: "TGProfileObject"}, userId: {from: "userId", via: "TGProfileInt64"},
        hasUser: {from: "hasUser", via: "TGProfileBool"}, noUser: {from: "hasUser", via: "TGProfileNotBool"},
        isSwitch: {from: "isSwitch", via: "TGProfileBool"}, isDisclosure: {from: "isSwitch", via: "TGProfileNotBool"},
        image: {from: "image", via: "TGProfileObject"}, needsDownload: {from: "needsDownload", via: "TGProfileBool"}}},
    members: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileFields.h"],
      fields: {key: {from: "key", via: "TGProfileText"}, title: {from: "title", via: "TGProfileText"},
        detail: {from: "detail", via: "TGProfileText"}, on: {from: "on", via: "TGProfileBool"},
        height: {from: "height", via: "TGProfileInt"}, selectable: {from: "selectable", via: "TGProfileBool"},
        plainDetail: {from: "selectable", via: "TGProfileNotBool"}, detailData: {from: "detailData", via: "TGProfileObject"},
        buttonsData: {from: "buttonsData", via: "TGProfileObject"}, userId: {from: "userId", via: "TGProfileInt64"},
        hasUser: {from: "hasUser", via: "TGProfileBool"}, noUser: {from: "hasUser", via: "TGProfileNotBool"},
        isSwitch: {from: "isSwitch", via: "TGProfileBool"}, isDisclosure: {from: "isSwitch", via: "TGProfileNotBool"},
        image: {from: "image", via: "TGProfileObject"}, needsDownload: {from: "needsDownload", via: "TGProfileBool"}}},
    photos: {model: "NSDictionary", access: "dictionary", imports: ["TGProfileFields.h"],
      fields: {key: {from: "key", via: "TGProfileText"}, title: {from: "title", via: "TGProfileText"},
        detail: {from: "detail", via: "TGProfileText"}, on: {from: "on", via: "TGProfileBool"},
        height: {from: "height", via: "TGProfileInt"}, selectable: {from: "selectable", via: "TGProfileBool"},
        plainDetail: {from: "selectable", via: "TGProfileNotBool"}, detailData: {from: "detailData", via: "TGProfileObject"},
        buttonsData: {from: "buttonsData", via: "TGProfileObject"}, userId: {from: "userId", via: "TGProfileInt64"},
        hasUser: {from: "hasUser", via: "TGProfileBool"}, noUser: {from: "hasUser", via: "TGProfileNotBool"},
        isSwitch: {from: "isSwitch", via: "TGProfileBool"}, isDisclosure: {from: "isSwitch", via: "TGProfileNotBool"},
        image: {from: "image", via: "TGProfileObject"}, needsDownload: {from: "needsDownload", via: "TGProfileBool"}}},
  },
};

export default (
  <Screen title={dto.pageTitle} tableStyle="grouped" plainWhen={dto.isPlain} fidelity="settings_grouped_lines" footerHeight={7}>
    <ProfileHeader variant={dto.headerVariantIsGroup} userId={dto.headerUserId} chatId={dto.headerChatId} chat={dto.headerIsChat}
      title={dto.headerTitle} badge={dto.headerBadge} badgeTone={dto.headerBadgeTone}
      badgeImage={dto.headerBadgeImage} badgeAnimation={dto.headerBadgeAnimation}
      status={dto.headerStatus} statusDate={dto.headerStatusDate} height={dto.headerHeight}
      onAvatarPress={delegate.avatarPressed} onStatusPress={delegate.statusPressed} />
    <PhotoViewer photos={dto.photos} onPageChange={delegate.photoPaged}
      onLongPress={delegate.photoLongPressed} onPhotoRequest={delegate.photoRequested} />
    <Section id="story" when={dto.showsStory} untitledHeader={dto.storyHeader} untitledFooter={dto.storyFooter}>
      <Component id="story" data={{type: "TGProfileButtonsRowData", factory: "dataWithData:", args: [dto.storyData]}} height={43} />
    </Section>
    <Section id="details" untitledHeader={dto.detailsHeader} untitledFooter={dto.detailsFooter}>
      <FlatList data={dto.details} keyExtractor="key">
        <Component when={item.selectable} data={{type: "TGProfileDetailRowData", factory: "dataWithData:", args: [item.detailData]}}
          height={item.height} onPress={{select: true}} />
        <Component when={item.plainDetail} data={{type: "TGProfileDetailRowData", factory: "dataWithData:", args: [item.detailData]}}
          height={item.height} />
      </FlatList>
    </Section>
    <Section id="actions" untitledHeader={dto.actionsHeader} untitledFooter={dto.actionsFooter}>
      <FlatList data={dto.actions} keyExtractor="key">
        <Component data={{type: "TGProfileButtonsRowData", factory: "dataWithData:", args: [item.buttonsData]}} height={item.height} />
      </FlatList>
    </Section>
    <Section id="personal" when={dto.showsPersonal} untitledHeader={dto.personalHeader} untitledFooter={dto.personalFooter}>
      <Cell id="personal" title={dto.personalTitle} accessory="disclosure" onPress={delegate.openPersonal} />
    </Section>
    <Section id="manage" when={dto.showsManage} untitledHeader={dto.manageHeader} untitledFooter={dto.manageFooter}>
      <FlatList data={dto.manage} keyExtractor="key">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.on} onValueChange={{toggle: true}} />
        <Cell when={item.isDisclosure} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="members" when={dto.showsMembers} untitledHeader={dto.membersHeader} untitledFooter={dto.membersFooter}>
      <FlatList data={dto.members} keyExtractor="userId">
        <Cell when={item.hasUser} title={item.title} subtitle={item.detail} accessory="avatar" userId={item.userId} onPress={{select: true}} />
        <Cell when={item.noUser} title={item.title} subtitle={item.detail} accessory="avatar" userId={item.userId} />
      </FlatList>
    </Section>
    <Section id="media" untitledHeader={dto.mediaHeader} untitledFooter={dto.mediaFooter}>
      <Cell id="notifications" when={dto.notificationsVisible} title={{key: "Notifications.Title"}} accessory="switch"
        value={dto.notificationsOn} onValueChange={delegate.notificationsChanged} />
      <Cell id="shared_media" title={{key: "GroupInfo.SharedMedia"}} detail={dto.sharedDetail} accessory="disclosure"
        busy={dto.sharedBusy} onPress={delegate.sharedMediaTapped} />
    </Section>
    <Section id="delete" when={dto.showsDelete} untitledHeader={dto.deleteHeader} untitledFooter={dto.deleteFooter}>
      <Cell id="delete" title={{key: "UserInfo.DeleteContact"}} destructive onPress={delegate.deleteContact} />
    </Section>
  </Screen>
);
