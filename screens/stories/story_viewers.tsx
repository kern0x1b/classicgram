import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {viewers: {list: "item"}, footerText: "text", canLoadMore: "bool", showsRetry: "bool"},
  item: {viewerId: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {footerText: {bridge: "footerText", args: []}, canLoadMore: {bridge: "canLoadMore", args: []}, showsRetry: {bridge: "showsRetry", args: []}},
  list: {items: "viewers", model: "TGStoryViewer", access: "object", imports: ["TGStoryViewer.h", "TGStoryViewersFields.h"],
    fields: {viewerId: {from: "identifier"}, title: {from: "self", via: "TGStoryViewersTitle"}, subtitle: {from: "self", via: "TGStoryViewersSubtitle"}}},
};

export default (
  <Screen title={{key: "Story.ViewList.TitleViewers"}} tableStyle="plain" fidelity="settings_grouped"
    rightItem={{title: {key: "Contacts.Sort"}, onPress: delegate.sortPressed, bold: false}}>
    <Section footer={dto.footerText} hasMore={dto.canLoadMore} onLoadMore={delegate.loadMore}>
      <FlatList data={dto.viewers} keyExtractor="viewerId">
        <Cell title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsRetry}>
      <Cell title={{key: "Common.Retry"}} onPress={delegate.retryLoad} />
    </Section>
  </Screen>
);
