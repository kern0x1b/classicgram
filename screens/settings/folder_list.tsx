import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {folders: {list: "item"}, actions: {list: "item"}, recommended: {list: "item"}, hasRecommended: "bool", listFooter: "text"},
  item: {key: "text", title: "text", detail: "text", value: "bool", isAll: "bool", isFolder: "bool", isNewFolder: "bool", isTags: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {hasRecommended: {bridge: "hasRecommended", args: []}, listFooter: {bridge: "listFooter", args: []}},
  lists: {
    folders: {model: "TGFolderListRow", access: "object", imports: ["TGFolderListRow.h", "TGFolderListRowFields.h"],
      fields: {key: {from: "key"}, title: {from: "self", via: "TGFolderListRowTitle"},
        detail: {from: "self", via: "TGFolderListRowDetail"}, value: {from: "value"},
        isAll: {from: "isAll"}, isFolder: {from: "isFolder"}, isNewFolder: {from: "isNewFolder"}, isTags: {from: "isTags"}}},
    actions: {model: "TGFolderListRow", access: "object", imports: ["TGFolderListRow.h", "TGFolderListRowFields.h"],
      fields: {key: {from: "key"}, title: {from: "self", via: "TGFolderListRowTitle"},
        detail: {from: "self", via: "TGFolderListRowDetail"}, value: {from: "value"},
        isAll: {from: "isAll"}, isFolder: {from: "isFolder"}, isNewFolder: {from: "isNewFolder"}, isTags: {from: "isTags"}}},
    recommended: {model: "TGFolderListRow", access: "object", imports: ["TGFolderListRow.h", "TGFolderListRowFields.h"],
      fields: {key: {from: "key"}, title: {from: "self", via: "TGFolderListRowTitle"},
        detail: {from: "self", via: "TGFolderListRowDetail"}, value: {from: "value"},
        isAll: {from: "isAll"}, isFolder: {from: "isFolder"}, isNewFolder: {from: "isNewFolder"}, isTags: {from: "isTags"}}},
  },
};

export default (
  <Screen title={{key: "ChatListFolderSettings.Title"}} tableStyle="grouped" fidelity="settings_grouped" editable={true} onEditingEnd={delegate.commitOrder}>
    <Section id="folders" onReorder={delegate.moveFrom}>
      <FlatList data={dto.folders} keyExtractor="key">
        <Cell when={item.isAll} title={item.title} detail={item.detail} />
        <Cell when={item.isFolder} title={item.title} detail={item.detail} accessory="disclosure" onPress={{select: true}}
          removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} />
      </FlatList>
    </Section>
    <Section footer={dto.listFooter}>
      <FlatList data={dto.actions} keyExtractor="key">
        <Cell when={item.isNewFolder} title={item.title} onPress={{select: true}} />
        <Cell when={item.isTags} title={item.title} accessory="switch" value={item.value} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "ChatListFolder.RecommendedSectionTitle"}} when={dto.hasRecommended}>
      <FlatList data={dto.recommended} keyExtractor="key">
        <Cell title={item.title} detail={item.detail} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
