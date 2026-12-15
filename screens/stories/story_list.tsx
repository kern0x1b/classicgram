import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {stories: {list: "item"}, pageTitle: "text", isAlbumsList: "bool", canLoadMore: "bool", loadFailed: "bool", loadFailedText: "text"},
  item: {identifier: "text", title: "text", detail: "text",
    disclosureWithLongPress: "bool", disclosureOnly: "bool", plainWithLongPress: "bool", plainOnly: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {pageTitle: {bridge: "pageTitle", args: []}, isAlbumsList: {bridge: "isAlbumsList", args: []}, canLoadMore: {bridge: "canLoadMore", args: []}, loadFailed: {bridge: "loadFailed", args: []}, loadFailedText: {bridge: "loadFailedText", args: []}},
  list: {items: "stories", model: "TGStoryListRowModel", access: "object", imports: ["TGStoryListRowModel.h"],
    fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"},
      disclosureWithLongPress: {from: "disclosureWithLongPress"}, disclosureOnly: {from: "disclosureOnly"},
      plainWithLongPress: {from: "plainWithLongPress"}, plainOnly: {from: "plainOnly"}}},
};

export default (
  <Screen title={dto.pageTitle} tableStyle="plain" fidelity="settings_grouped_lines"
    rightItem={{title: {key: "ChatList.ContextMenuBadgeNew"}, onPress: delegate.createAlbumPressed, bold: false, visible: dto.isAlbumsList}}>
    <Section hasMore={dto.canLoadMore} onLoadMore={delegate.loadMore}>
      <FlatList data={dto.stories} keyExtractor="identifier">
        <Cell when={item.disclosureWithLongPress} title={item.title} subtitle={item.detail} accessory="disclosure" onPress={{select: true}} onLongPress={{longPress: true}} />
        <Cell when={item.disclosureOnly} title={item.title} subtitle={item.detail} accessory="disclosure" onPress={{select: true}} />
        <Cell when={item.plainWithLongPress} title={item.title} subtitle={item.detail} onPress={{select: true}} onLongPress={{longPress: true}} />
        <Cell when={item.plainOnly} title={item.title} subtitle={item.detail} onPress={{select: true}} />
      </FlatList>
      <Cell when={dto.loadFailed} title={{key: "Common.Retry"}} subtitle={dto.loadFailedText} onPress={delegate.retryLoadMore} />
    </Section>
  </Screen>
);
