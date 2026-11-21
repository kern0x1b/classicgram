import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, AvatarPicker, Cell, TextInput } from "uigen";

export const contract: ScreenContract = {
  content: {
    phones: {list: "item"}, photo: "object", firstName: "text", lastName: "text",
    screenTitle: "text", phoneStatus: "text", canSave: "bool",
    hasOptions: "bool", showsQRSection: "bool", showsPhoto: "bool", hidesPhoto: "bool",
    hasSync: "bool", offersShareException: "bool", syncToPhone: "bool", sharePhoneNumber: "bool",
  },
  item: {
    rowId: "text", key: "int", editable: "bool", knownWithPhone: "bool", knownHidden: "bool",
    label: "text", text: "text", canRemove: "bool",
  },
  load: {bridge: "loadWithCompletion"},
  derived: {
    photo: {bridge: "photo", args: []},
    firstName: {bridge: "firstName", args: []},
    lastName: {bridge: "lastName", args: []},
    screenTitle: {bridge: "screenTitle", args: []},
    phoneStatus: {bridge: "phoneStatus", args: []},
    canSave: {bridge: "canSave", args: []},
    hasOptions: {bridge: "hasOptions", args: []},
    showsQRSection: {bridge: "showsQRSection", args: []},
    showsPhoto: {bridge: "showsPhoto", args: []},
    hidesPhoto: {bridge: "hidesPhoto", args: []},
    hasSync: {bridge: "hasSync", args: []},
    offersShareException: {bridge: "offersShareException", args: []},
    syncToPhone: {bridge: "syncToPhone", args: []},
    sharePhoneNumber: {bridge: "sharePhoneNumber", args: []},
  },
  list: {
    items: "phones", model: "TGNewContactPhoneRow", access: "object",
    imports: ["TGNewContactPhoneRow.h"],
    fields: {
      rowId: {from: "rowId"},
      key: {from: "key"},
      editable: {from: "editable"},
      knownWithPhone: {from: "knownWithPhone"},
      knownHidden: {from: "knownHidden"},
      label: {from: "label"},
      text: {from: "text"},
      canRemove: {from: "canRemove"},
    },
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelTapped}}
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.doneTapped, enabled: dto.canSave}}>
    <AvatarPicker image={dto.photo} onPick={delegate.photoPicked} placeholder="profile" height={112}
      addCaption={{key: "NewContact.PhotoAdd"}} photoCaption={{key: "NewContact.PhotoPhoto"}}
      sources={{camera: {key: "Common.TakePhoto"}, library: {key: "Media.ChooseFromGallery"}}}
      when={dto.showsPhoto}>
      <TextInput id="first" value={dto.firstName} placeholder={{key: "UserInfo.FirstNamePlaceholder"}}
        onChangeText={delegate.setFirstName} returns="next" maxLength={64} />
      <TextInput id="last" value={dto.lastName} placeholder={{key: "UserInfo.LastNamePlaceholder"}}
        onChangeText={delegate.setLastName} />
    </AvatarPicker>
    <Section id="names" when={dto.hidesPhoto} untitledHeader={10}>
      <TextInput id="first_name" value={dto.firstName} placeholder={{key: "UserInfo.FirstNamePlaceholder"}}
        onChangeText={delegate.setFirstName} returns="next" maxLength={64} />
      <TextInput id="last_name" value={dto.lastName} placeholder={{key: "UserInfo.LastNamePlaceholder"}}
        onChangeText={delegate.setLastName} />
    </Section>
    <Section id="phones" untitledHeader={10} untitledFooter={0} footer={dto.phoneStatus}>
      <FlatList data={dto.phones} keyExtractor="rowId">
        <TextInput when={item.editable} title={item.label} titleColumn value={item.text}
          placeholder={{key: "UserInfo.PhonePlaceholder"}} sanitize="phone" prefill="+" returns="next"
          onChangeText={{change: true}} onFocus={{focus: true}} onPress={{select: true}}
          removeControl removable={item.canRemove} removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
        <TextInput when={item.knownWithPhone} title={item.label} titleColumn value={item.text} disabled
          onChangeText={{change: true}} />
        <TextInput when={item.knownHidden} title={item.label} titleColumn value={item.text} disabled tone="muted"
          onChangeText={{change: true}} />
      </FlatList>
    </Section>
    <Section id="options" when={dto.hasOptions} untitledHeader={10}>
      <Cell id="option_sync" when={dto.hasSync} title={{key: "AddContact.SyncToPhone"}}
        accessory="switch" titleStyle="bold17" value={dto.syncToPhone} onValueChange={delegate.setSyncToPhone} />
      <Cell id="option_share" when={dto.offersShareException} title={{key: "Conversation.ShareMyPhoneNumber"}}
        accessory="switch" titleStyle="bold17" value={dto.sharePhoneNumber} onValueChange={delegate.setSharePhoneNumber} />
    </Section>
    <Section id="qr" when={dto.showsQRSection} untitledHeader={10}>
      <Cell id="qr" title={{key: "AddContact.AddQR"}} onPress={delegate.qrTapped} />
    </Section>
  </Screen>
);
