import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {posters: {list: "item"}},
  item: {posterId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "posters", model: "NSDictionary", access: "dictionary", imports: ["TGHiddenPosterFields.h"],
    fields: {posterId: {from: "id", via: "TGHiddenPosterId"}, title: {from: "name", via: "TGHiddenPosterName"}}},
};

export default (
  <Screen title={{key: "Story.Privacy.HideMyStoriesFrom"}} tableStyle="plain" fidelity="settings_grouped">
    <Section footer={{key: "HiddenStories.SwipeToUnhideFooter"}} status={{loading: {key: "Channel.NotificationLoading"}, failed: {key: "HiddenStories.LoadFailed"}, empty: {key: "HiddenStories.EmptyFooter"}}} removeTitle={{key: "ChatList.ThreadUnhideAction"}} onRemove={delegate.unhidePosterAt}>
      <FlatList data={dto.posters} keyExtractor="posterId">
        <Cell title={item.title} titleStyle="bold17" />
      </FlatList>
    </Section>
  </Screen>
);
