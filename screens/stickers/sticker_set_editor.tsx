import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {fields: {list: "item"}, stickers: {list: "item"}, screenTitle: "text", showsCreate: "bool", showsActions: "bool", canCreate: "bool", isCreated: "bool", stickersFooterText: "text"},
  item: {identifier: "text", title: "text", detail: "text", emoji: "text", pending: "bool", path: "text", uniqueId: "text", thumbFileId: "int64", isSticker: "bool", isAdd: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, showsCreate: {bridge: "showsCreate", args: []}, showsActions: {bridge: "showsActions", args: []}, canCreate: {bridge: "canCreate", args: []}, isCreated: {bridge: "isCreated", args: []}, stickersFooterText: {bridge: "stickersFooterText", args: []}},
  lists: {
    fields: {model: "TGStickerSetEditorRowModel", access: "object", imports: ["TGStickerSetEditorRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, emoji: {from: "emoji"}, pending: {from: "pending"}, path: {from: "path"}, uniqueId: {from: "uniqueId"}, thumbFileId: {from: "thumbFileId"}, isSticker: {from: "isSticker"}, isAdd: {from: "isAdd"}}},
    stickers: {model: "TGStickerSetEditorRowModel", access: "object", imports: ["TGStickerSetEditorRowModel.h"],
      fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}, emoji: {from: "emoji"}, pending: {from: "pending"}, path: {from: "path"}, uniqueId: {from: "uniqueId"}, thumbFileId: {from: "thumbFileId"}, isSticker: {from: "isSticker"}, isAdd: {from: "isAdd"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped" editable={true} editableLeft={true}
    rightItems={[
      {title: {key: "Common.Create"}, onPress: delegate.createTapped, enabled: dto.canCreate, visible: dto.showsCreate, bold: true},
      {title: {key: "Common.More"}, onPress: delegate.actionsTapped, visible: dto.showsActions},
    ]}>
    <Section when={dto.isCreated}>
      <FlatList data={dto.fields} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section id="stickers" footer={dto.stickersFooterText} onReorder={delegate.move}>
      <FlatList data={dto.stickers} keyExtractor="identifier">
        <Component when={item.isSticker}
          data={{type: "TGStickerRowData", factory: "dataWithEmoji:pending:path:uniqueId:thumbFileId:", args: [item.emoji, item.pending, item.path, item.uniqueId, item.thumbFileId]}}
          height={51} onPress={{select: true}} />
        <Cell when={item.isAdd} title={{key: "StickerPack.AddSticker"}} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
