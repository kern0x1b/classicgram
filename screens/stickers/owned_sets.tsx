import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell, Component } from "uigen";

export const contract: ScreenContract = {
  content: {sets: {list: "item"}, setsFooter: "text", isLoading: "bool", canLoadMore: "bool"},
  item: {setId: "int64", cover: "object", title: "text", countText: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    setsFooter: {bridge: "setsFooter", args: []},
    isLoading: {bridge: "isLoading", args: []},
    canLoadMore: {bridge: "canLoadMore", args: []},
  },
  list: {items: "sets", model: "TGTableStickerSetRowData", access: "object", imports: ["TGTableStickerSetRowData.h"],
    fields: {setId: {from: "setId"}, cover: {from: "cover"}, title: {from: "title"}, countText: {from: "countText"}}},
};

export default (
  <Screen title={{key: "Stickers.MyStickerSets"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section>
      <Cell title={{key: "ImportStickerPack.CreateNewStickerSet"}} onPress={delegate.createTapped} />
    </Section>
    <Section footer={dto.setsFooter}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading}}
      hasMore={dto.canLoadMore} onLoadMore={delegate.loadMoreSets}>
      <FlatList data={dto.sets} keyExtractor="setId">
        <Component data={{type: "TGTableStickerSetRowData", factory: "dataWithSetId:cover:title:countText:", args: [item.setId, item.cover, item.title, item.countText]}}
          height={44} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
