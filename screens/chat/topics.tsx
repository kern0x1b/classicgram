import type { ScreenContract } from "uigen";
import { Screen, Section, SearchBar, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {
    pinned: {list: "item"}, topics: {list: "item"},
    screenTitle: "text", showsPinnedSection: "bool", hasMoreTopics: "bool",
    showsNewTopicButton: "bool", canReorder: "bool",
  },
  item: {identifier: "text", topic: "object", avatar: "object", canDelete: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    screenTitle: {bridge: "screenTitle", args: []},
    showsPinnedSection: {bridge: "showsPinnedSection", args: []},
    hasMoreTopics: {bridge: "hasMoreTopics", args: []},
    showsNewTopicButton: {bridge: "showsNewTopicButton", args: []},
    canReorder: {bridge: "canReorder", args: []},
  },
  lists: {
    pinned: {model: "TGTopicRowModel", access: "object", imports: ["TGTopicRowModel.h"],
      fields: {identifier: {from: "identifier"}, topic: {from: "topic"}, avatar: {from: "avatar"}, canDelete: {from: "canDelete"}}},
    topics: {model: "TGTopicRowModel", access: "object", imports: ["TGTopicRowModel.h"],
      fields: {identifier: {from: "identifier"}, topic: {from: "topic"}, avatar: {from: "avatar"}, canDelete: {from: "canDelete"}}},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="plain_rows" onEditingEnd={delegate.endReordering}
    onRefresh={delegate.reloadTopics}
    leftItems={[{title: {key: "Common.Edit"}, onPress: delegate.editPressed, enabled: dto.canReorder, visible: !dto.isEditing, bold: false}]}
    rightItems={[
      {title: {key: "ChatList.ContextMenuBadgeNew"}, onPress: delegate.newTopicPressed, visible: dto.showsNewTopicButton, bold: false},
      {title: {key: "Common.Done"}, onPress: delegate.finishReordering, visible: dto.isEditing, bold: true},
    ]}>
    <SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.searchChanged} onSubmit={delegate.searchSubmitted} />
    <Section when={dto.showsPinnedSection} onReorder={delegate.moveFrom}>
      <FlatList data={dto.pinned} keyExtractor="identifier">
        <Component data={{type: "TGTopicRowData", factory: "dataForTopic:avatar:", args: [item.topic, item.avatar]}} height={73}
          onPress={{select: true}} onLongPress={{longPress: true}}
          removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} removable={item.canDelete} />
      </FlatList>
    </Section>
    <Section hasMore={dto.hasMoreTopics} onLoadMore={delegate.loadMoreTopics}>
      <FlatList data={dto.topics} keyExtractor="identifier">
        <Component data={{type: "TGTopicRowData", factory: "dataForTopic:avatar:", args: [item.topic, item.avatar]}} height={73}
          onPress={{select: true}} onLongPress={{longPress: true}}
          removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} removable={item.canDelete} />
      </FlatList>
    </Section>
  </Screen>
);
