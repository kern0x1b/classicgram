import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList, Component, SearchBar, Segmented } from "uigen";

export const contract: ScreenContract = {
  content: {
    topics: {list: "item"}, topicHits: {list: "item"}, messageHits: {list: "item"}, statusRows: {list: "item"},
    screenTitle: "text", barTitle: "text", scopeTitles: "texts", scopeIndex: "int",
    showsReminders: "bool", reminderCount: "int",
    showsTopics: "bool", showsTopicHits: "bool", showsMessageHits: "bool", showsMessageTail: "bool",
    canLoadMoreTopics: "bool", canLoadMoreMessages: "bool",
    showsStatus: "bool"
  },
  item: {identifier: "text", rowData: "object", title: "text", subtitle: "text", height: "int"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    barTitle: {bridge: "barTitle", args: []},
    scopeTitles: {bridge: "scopeTitles", args: []},
    scopeIndex: {bridge: "scopeIndex", args: []},
    showsReminders: {bridge: "showsReminders", args: []},
    reminderCount: {bridge: "reminderCount", args: []},
    showsTopics: {bridge: "showsTopics", args: []},
    showsTopicHits: {bridge: "showsTopicHits", args: []},
    showsMessageHits: {bridge: "showsMessageHits", args: []},
    showsMessageTail: {bridge: "showsMessageTail", args: []},
    canLoadMoreTopics: {bridge: "canLoadMoreTopics", args: []},
    canLoadMoreMessages: {bridge: "canLoadMoreMessages", args: []},
    showsStatus: {bridge: "showsStatus", args: []}
  },
  lists: {
    topics: {model: "TGSavedRow", access: "object", imports: ["TGSavedRow.h"],
      fields: {identifier: {from: "identifier"}, rowData: {from: "rowData"}, title: {from: "title"}, subtitle: {from: "subtitle"}, height: {from: "height"}}},
    topicHits: {model: "TGSavedRow", access: "object", imports: ["TGSavedRow.h"],
      fields: {identifier: {from: "identifier"}, rowData: {from: "rowData"}, title: {from: "title"}, subtitle: {from: "subtitle"}, height: {from: "height"}}},
    messageHits: {model: "TGSavedRow", access: "object", imports: ["TGSavedRow.h"],
      fields: {identifier: {from: "identifier"}, rowData: {from: "rowData"}, title: {from: "title"}, subtitle: {from: "subtitle"}, height: {from: "height"}}},
    statusRows: {model: "TGSavedRow", access: "object", imports: ["TGSavedRow.h"],
      fields: {identifier: {from: "identifier"}, rowData: {from: "rowData"}, title: {from: "title"}, subtitle: {from: "subtitle"}, height: {from: "height"}}}
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="plain_rows"
    rightItem={{title: dto.barTitle, onPress: delegate.barPressed}}>
    <SearchBar placeholder={{key: "Chat.SearchTagsPlaceholder"}} onChangeText={delegate.searchChanged} />
    <Segmented items={dto.scopeTitles} selected={dto.scopeIndex} onChange={delegate.scopeSelected} placement="bar" background="scope" inset={6} touch="down" style="scopePlates" />
    <Section when={dto.showsReminders}>
      <Cell title={{key: "ScheduledMessages.RemindersCount", args: [{format: "count", source: dto.reminderCount}]}} onPress={delegate.showReminders} />
    </Section>
    <Section when={dto.showsTopics} hasMore={dto.canLoadMoreTopics} onLoadMore={delegate.reloadTopics} onReorder={delegate.moveTopicFrom}>
      <FlatList data={dto.topics} keyExtractor="identifier">
        <Component data={{type: "TGTableChatRowData", factory: "dataWithRow:", args: [item.rowData]}} height={73}
          onPress={{select: true}} onLongPress={{longPress: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsTopicHits} header={{key: "DialogList.TabTitle"}}>
      <FlatList data={dto.topicHits} keyExtractor="identifier">
        <Component data={{type: "TGTableChatRowData", factory: "dataWithRow:", args: [item.rowData]}} height={73}
          onPress={{select: true}} onLongPress={{longPress: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsMessageHits} header={{key: "DialogList.SearchSectionMessages"}} hasMore={dto.canLoadMoreMessages} onLoadMore={delegate.loadMoreMessages}>
      <FlatList data={dto.messageHits} keyExtractor="identifier">
        <Cell title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.showsMessageTail} hasMore={dto.canLoadMoreMessages} onLoadMore={delegate.loadMoreMessages} />
    <Section when={dto.showsStatus}>
      <FlatList data={dto.statusRows} keyExtractor="identifier">
        <Component data={{type: "TGTableMessageRowData", factory: "dataWithRow:", args: [item.rowData]}} height={item.height} />
      </FlatList>
    </Section>
  </Screen>
);
