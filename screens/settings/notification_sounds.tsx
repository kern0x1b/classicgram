import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {sounds: {list: "item"}, soundsFooter: "text", isLoading: "bool", loadFailedNotice: "bool"},
  item: {soundId: "int64", title: "text", trailing: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {soundsFooter: {bridge: "soundsFooter", args: []}, isLoading: {bridge: "isLoading", args: []}, loadFailedNotice: {bridge: "loadFailedNotice", args: []}},
  list: {items: "sounds", model: "TDNotificationSound", access: "object", imports: ["TDNotificationSound.h", "TGSoundFields.h"],
    fields: {soundId: {from: "identifier"}, title: {from: "self", via: "TGSoundTitle"}, trailing: {from: "self", via: "TGSoundDuration"}}},
};

export default (
  <Screen title={{key: "Notifications.AlertTones"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={dto.soundsFooter}
      status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, failed: {key: "Notifications.SavedSoundsLoadFailed"}, failedWhen: dto.loadFailedNotice}}>
      <FlatList data={dto.sounds} keyExtractor="soundId">
        <Cell title={item.title} trailing={item.trailing} onPress={{select: true}} onLongPress={{longPress: true}} />
      </FlatList>
    </Section>
  </Screen>
);
