import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, TextInput, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    detailRows: {list: "item"},
    includeRows: {list: "item"},
    excludeRows: {list: "item"},
    inviteRows: {list: "item"},
    deleteRows: {list: "item"},
    screenTitle: "text",
    canSave: "bool",
    draftLoaded: "bool",
    showsFolderSections: "bool"
  },
  item: {identifier: "text", title: "text", detail: "text", value: "bool", removable: "bool", enabled: "bool", colourId: "int64", colours: "object", chatId: "int64", isName: "bool", isIcon: "bool", isColour: "bool", isSwitch: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    canSave: {bridge: "canSave", args: []},
    draftLoaded: {bridge: "draftLoaded", args: []},
    showsFolderSections: {bridge: "showsFolderSections", args: []}
  },
  lists: {
    detailRows: {model: "NSDictionary", access: "dictionary", imports: ["TGFolderEditorFields.h", "TGTableColourSwatchData.h"],
      fields: {identifier: {from: "identifier", via: "TGFolderEditorIdentifier"}, title: {from: "self", via: "TGFolderEditorTitle"}, detail: {from: "self", via: "TGFolderEditorDetail"}, value: {from: "self", via: "TGFolderEditorValue"}, removable: {from: "self", via: "TGFolderEditorRemovable"}, enabled: {from: "self", via: "TGFolderEditorEnabled"}, colourId: {from: "self", via: "TGFolderEditorColourId"}, colours: {from: "self", via: "TGFolderEditorColours"}, chatId: {from: "self", via: "TGFolderEditorChatId"}, isName: {from: "self", via: "TGFolderEditorIsName"}, isIcon: {from: "self", via: "TGFolderEditorIsIcon"}, isColour: {from: "self", via: "TGFolderEditorIsColour"}, isSwitch: {from: "self", via: "TGFolderEditorIsSwitch"}}},
    includeRows: {model: "NSDictionary", access: "dictionary", imports: ["TGFolderEditorFields.h"],
      fields: {identifier: {from: "identifier", via: "TGFolderEditorIdentifier"}, title: {from: "self", via: "TGFolderEditorTitle"}, detail: {from: "self", via: "TGFolderEditorDetail"}, value: {from: "self", via: "TGFolderEditorValue"}, removable: {from: "self", via: "TGFolderEditorRemovable"}, enabled: {from: "self", via: "TGFolderEditorEnabled"}, colourId: {from: "self", via: "TGFolderEditorColourId"}, colours: {from: "self", via: "TGFolderEditorColours"}, chatId: {from: "self", via: "TGFolderEditorChatId"}, isName: {from: "self", via: "TGFolderEditorIsName"}, isIcon: {from: "self", via: "TGFolderEditorIsIcon"}, isColour: {from: "self", via: "TGFolderEditorIsColour"}, isSwitch: {from: "self", via: "TGFolderEditorIsSwitch"}}},
    excludeRows: {model: "NSDictionary", access: "dictionary", imports: ["TGFolderEditorFields.h"],
      fields: {identifier: {from: "identifier", via: "TGFolderEditorIdentifier"}, title: {from: "self", via: "TGFolderEditorTitle"}, detail: {from: "self", via: "TGFolderEditorDetail"}, value: {from: "self", via: "TGFolderEditorValue"}, removable: {from: "self", via: "TGFolderEditorRemovable"}, enabled: {from: "self", via: "TGFolderEditorEnabled"}, colourId: {from: "self", via: "TGFolderEditorColourId"}, colours: {from: "self", via: "TGFolderEditorColours"}, chatId: {from: "self", via: "TGFolderEditorChatId"}, isName: {from: "self", via: "TGFolderEditorIsName"}, isIcon: {from: "self", via: "TGFolderEditorIsIcon"}, isColour: {from: "self", via: "TGFolderEditorIsColour"}, isSwitch: {from: "self", via: "TGFolderEditorIsSwitch"}}},
    inviteRows: {model: "NSDictionary", access: "dictionary", imports: ["TGFolderEditorFields.h"],
      fields: {identifier: {from: "identifier", via: "TGFolderEditorIdentifier"}, title: {from: "self", via: "TGFolderEditorTitle"}, detail: {from: "self", via: "TGFolderEditorDetail"}, value: {from: "self", via: "TGFolderEditorValue"}, removable: {from: "self", via: "TGFolderEditorRemovable"}, enabled: {from: "self", via: "TGFolderEditorEnabled"}, colourId: {from: "self", via: "TGFolderEditorColourId"}, colours: {from: "self", via: "TGFolderEditorColours"}, chatId: {from: "self", via: "TGFolderEditorChatId"}, isName: {from: "self", via: "TGFolderEditorIsName"}, isIcon: {from: "self", via: "TGFolderEditorIsIcon"}, isColour: {from: "self", via: "TGFolderEditorIsColour"}, isSwitch: {from: "self", via: "TGFolderEditorIsSwitch"}}},
    deleteRows: {model: "NSDictionary", access: "dictionary", imports: ["TGFolderEditorFields.h"],
      fields: {identifier: {from: "identifier", via: "TGFolderEditorIdentifier"}, title: {from: "self", via: "TGFolderEditorTitle"}, detail: {from: "self", via: "TGFolderEditorDetail"}, value: {from: "self", via: "TGFolderEditorValue"}, removable: {from: "self", via: "TGFolderEditorRemovable"}, enabled: {from: "self", via: "TGFolderEditorEnabled"}, colourId: {from: "self", via: "TGFolderEditorColourId"}, colours: {from: "self", via: "TGFolderEditorColours"}, chatId: {from: "self", via: "TGFolderEditorChatId"}, isName: {from: "self", via: "TGFolderEditorIsName"}, isIcon: {from: "self", via: "TGFolderEditorIsIcon"}, isColour: {from: "self", via: "TGFolderEditorIsColour"}, isSwitch: {from: "self", via: "TGFolderEditorIsSwitch"}}}
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.saveDraft, enabled: dto.canSave}}>
    <Section when={dto.draftLoaded}>
      <FlatList data={dto.detailRows} keyExtractor="identifier">
        <TextInput when={item.isName} value={item.title} placeholder={{key: "ChatListFolder.NamePlaceholder"}} onChangeText={delegate.nameChanged} />
        <Cell when={item.isIcon} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Component when={item.isColour} data={{type: "TGTableColourSwatchData", factory: "dataWithSelectedColourId:colours:changed:", args: [item.colourId, item.colours]}} height={44} onChange={{change: true}} />
      </FlatList>
    </Section>
    <Section when={dto.draftLoaded} footer={{key: "ChatListFolder.IncludeSectionInfo"}}>
      <FlatList data={dto.includeRows} keyExtractor="identifier">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
        <Cell when={item.removable} title={item.title} accessory="avatar" chatId={item.chatId} removeTitle={{key: "ChatList.RemoveFolderAction"}} onRemove={{remove: true}} />
        <Cell when={item.enabled} title={item.title} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.draftLoaded} footer={{key: "ChatListFolder.ExcludeSectionInfo"}}>
      <FlatList data={dto.excludeRows} keyExtractor="identifier">
        <Cell when={item.isSwitch} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
        <Cell when={item.removable} title={item.title} accessory="avatar" chatId={item.chatId} removeTitle={{key: "ChatList.RemoveFolderAction"}} onRemove={{remove: true}} />
        <Cell when={item.enabled} title={item.title} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsFolderSections} footer={{key: "ChatListFolder.InviteLinksSectionInfo"}}>
      <FlatList data={dto.inviteRows} keyExtractor="identifier">
        <Cell when={item.removable} title={item.title} subtitle={item.detail} onPress={{select: true}} removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
        <Cell when={item.enabled} title={item.title} enabled={item.enabled} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsFolderSections}>
      <FlatList data={dto.deleteRows} keyExtractor="identifier">
        <Cell title={item.title} destructive onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
