import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {songs: {list: "item"}, songsFooter: "text"},
  item: {identifier: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {songsFooter: {bridge: "songsFooter", args: []}},
  list: {items: "songs", model: "TDAudio", access: "object", imports: ["TDAudio.h", "TGProfileAudioFields.h"],
    fields: {
      identifier: {position: true},
      title: {from: "self", via: "TGProfileAudioTitle"},
      subtitle: {from: "self", via: "TGProfileAudioSubtitle"},
    }},
};

export default (
  <Screen title={{key: "Attachment.ProfileMusic"}} tableStyle="grouped" fidelity="media_list"
    editable={true} editableLeft={true}
    rightItem={{title: {key: "Common.Add"}, onPress: delegate.addTapped, bold: false}}>
    <Section footer={dto.songsFooter}
      removeTitle={{key: "Common.Delete"}} onRemove={delegate.removeSongAt}
      onReorder={delegate.moveSongFrom}>
      <FlatList data={dto.songs} keyExtractor="identifier">
        <Cell title={item.title} subtitle={item.subtitle} />
      </FlatList>
    </Section>
  </Screen>
);
