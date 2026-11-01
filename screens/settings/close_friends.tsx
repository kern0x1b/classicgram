import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {items: {list: "item"}, captionText: "text"},
  item: {userId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  save: {bridge: "commit", args: [], success: {pop: true}, failure: {toast: {key: "Toast.CouldNotSaveCloseFriends"}}},
  derived: {captionText: {bridge: "captionText", args: []}},
};

export default (
  <Screen title={{key: "Story.Privacy.CategoryCloseFriends"}} tableStyle="plain" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Done"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={dto.captionText} status={{failed: {key: "CloseFriends.LoadFailedFooter"}}}>
      <FlatList data={dto.items} keyExtractor="userId">
        <Cell title={item.title} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
