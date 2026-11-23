import type { ScreenContract } from "uigen";
import { Screen, SearchBar, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    screenTitle: "text", searchVisible: "bool", showsCategories: "bool", showsEmojis: "bool", isSearching: "bool",
    isLoading: "bool", searchPending: "bool", categoriesFooter: "text", emojisFooter: "text",
    exactHeader: "text", suggestionsHeader: "text", suggestionsFooter: "text",
    categoryRows: {list: "item"}, emojiRows: {list: "item"}, exactRows: {list: "item"}, suggestionRows: {list: "item"},
  },
  item: {rowId: "int64", title: "text", detail: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []}, searchVisible: {bridge: "searchVisible", args: []},
    showsCategories: {bridge: "showsCategories", args: []}, showsEmojis: {bridge: "showsEmojis", args: []},
    isSearching: {bridge: "isSearching", args: []}, isLoading: {bridge: "isLoading", args: []},
    searchPending: {bridge: "searchPending", args: []}, categoriesFooter: {bridge: "categoriesFooter", args: []},
    emojisFooter: {bridge: "emojisFooter", args: []}, exactHeader: {bridge: "exactHeader", args: []},
    suggestionsHeader: {bridge: "suggestionsHeader", args: []}, suggestionsFooter: {bridge: "suggestionsFooter", args: []},
  },
  lists: {
    categoryRows: {model: "TGEmojiKeywordsRow", access: "object", imports: ["TGEmojiKeywordsRow.h"],
      fields: {rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}}},
    emojiRows: {model: "TGEmojiKeywordsRow", access: "object", imports: ["TGEmojiKeywordsRow.h"],
      fields: {rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}}},
    exactRows: {model: "TGEmojiKeywordsRow", access: "object", imports: ["TGEmojiKeywordsRow.h"],
      fields: {rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}}},
    suggestionRows: {model: "TGEmojiKeywordsRow", access: "object", imports: ["TGEmojiKeywordsRow.h"],
      fields: {rowId: {position: true}, title: {from: "title"}, detail: {from: "detail"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <SearchBar when={dto.searchVisible} placeholder={{key: "EmojiSearch.SearchEmojiPlaceholder"}} onChangeText={delegate.searchChanged} />
    <Section when={dto.showsCategories} footer={dto.categoriesFooter} status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading}}>
      <FlatList data={dto.categoryRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} accessory="disclosure" titleStyle="bold17" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsEmojis} footer={dto.emojisFooter}>
      <FlatList data={dto.emojiRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="regular24" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.isSearching} header={dto.exactHeader}>
      <FlatList data={dto.exactRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="regular24" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.isSearching} header={dto.suggestionsHeader} footer={dto.suggestionsFooter} status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.searchPending}}>
      <FlatList data={dto.suggestionRows} keyExtractor="rowId">
        <Cell title={item.title} detail={item.detail} titleStyle="regular24" detailStyle="regular16" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
