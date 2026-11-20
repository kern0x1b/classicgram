import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {speakers: {list: "item"}, callTitle: "text", callStatus: "text", callIsLive: "bool", speakersFooter: "text"},
  item: {senderId: "int64", name: "text", subtitle: "text", image: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    callTitle: {bridge: "callTitle", args: []},
    callStatus: {bridge: "callStatus", args: []},
    callIsLive: {bridge: "callIsLive", args: []},
    speakersFooter: {bridge: "speakersFooter", args: []},
  },
  list: {items: "speakers", model: "TGGroupCallSpeaker", access: "object", imports: ["TGGroupCallInfo.h", "TGGroupCallFields.h"],
    fields: {
      senderId: {from: "senderId"},
      name: {from: "name", via: "TGGroupCallName"},
      subtitle: {from: "self", via: "TGGroupCallSubtitle"},
      image: {from: "self", via: "TGGroupCallImage"},
    }},
};

export default (
  <Screen title={{key: "VoiceChat.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section headerSlot={{type: "TGTableCallSummaryData", factory: "dataWithTitle:status:live:", args: [dto.callTitle, dto.callStatus, dto.callIsLive], height: 76}}
      footer={dto.speakersFooter}>
      <FlatList data={dto.speakers} keyExtractor="senderId">
        <Cell title={item.name} subtitle={item.subtitle} image={item.image} />
      </FlatList>
    </Section>
  </Screen>
);
