import type { ScreenContract } from "uigen";
import { Screen, SearchBar, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {posts: {list: "item"}, statusText: "text", paidSearchTitle: "text", showsPaidSearch: "bool", canLoadMore: "bool", isLoading: "bool"},
  item: {identifier: "text", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {statusText: {bridge: "statusText", args: []}, paidSearchTitle: {bridge: "paidSearchTitle", args: []}, showsPaidSearch: {bridge: "showsPaidSearch", args: []}, canLoadMore: {bridge: "canLoadMore", args: []}, isLoading: {bridge: "isLoading", args: []}},
  list: {items: "posts", model: "TGPublicPostRowModel", access: "object", imports: ["TGPublicPostRowModel.h"],
    fields: {identifier: {from: "identifier"}, title: {from: "title"}, detail: {from: "detail"}}},
};

export default (
  <Screen title={{key: "DialogList.SearchSectionPublicPosts"}} tableStyle="plain" fidelity="settings_grouped"
    bottomButton={{title: dto.paidSearchTitle, onPress: delegate.paidSearchPressed, visible: dto.showsPaidSearch}}>
    <SearchBar placeholder={{key: "HashtagSearch.SearchPlaceholder"}}
      onChangeText={delegate.queryChanged} onSubmit={delegate.runSearch} status={dto.statusText} />
    <Section hasMore={dto.canLoadMore} onLoadMore={delegate.loadMorePosts}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading}}>
      <FlatList data={dto.posts} keyExtractor="identifier">
        <Cell title={item.title} subtitle={item.detail} detailLines={2} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
