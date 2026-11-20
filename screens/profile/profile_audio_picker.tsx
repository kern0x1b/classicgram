import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {audios: {list: "item"}, footerText: "text"},
  item: {position: "int64", title: "text", subtitle: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {footerText: {bridge: "pickerFooter", args: []}},
  list: {items: "audios", model: "NSDictionary", access: "dictionary", imports: ["TGProfileAudioPickerFields.h"],
    fields: {position: {position: true}, title: {from: "title", via: "TGProfileAudioPickerTitle"}, subtitle: {from: ["subtitle", "downloading"], via: "TGProfileAudioPickerSubtitle"}}},
};

export default (
  <Screen title={{key: "Settings.ProfileMusicChoose"}} tableStyle="plain" fidelity="media_list">
    <Section footer={dto.footerText}>
      <FlatList data={dto.audios} keyExtractor="position">
        <Cell title={item.title} subtitle={item.subtitle} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
