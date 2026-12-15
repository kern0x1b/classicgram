import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {actionRows: {list: "item"}, busy: "bool", fileTitle: "text", infoRows: {list: "item"}},
  item: {identifier: "text", title: "text", detail: "text", isLink: "bool", isDisclosure: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {busy: {bridge: "isBusy", args: []}, fileTitle: {bridge: "fileTitle", args: []}},
  lists: {
    infoRows: {model: "NSDictionary", access: "dictionary", imports: ["TGFileDetailsFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGFileDetailsIdentifier"},
        title: {from: "title", via: "TGFileDetailsTitle"},
        detail: {from: "detail", via: "TGFileDetailsDetail"},
        isLink: {from: "link", via: "TGFileDetailsIsLink"},
        isDisclosure: {from: "disclosure", via: "TGFileDetailsIsDisclosure"},
      }},
    actionRows: {model: "NSDictionary", access: "dictionary", imports: ["TGFileDetailsFields.h"],
      fields: {
        identifier: {from: "identifier", via: "TGFileDetailsIdentifier"},
        title: {from: "title", via: "TGFileDetailsTitle"},
        detail: {from: "detail", via: "TGFileDetailsDetail"},
        isLink: {from: "link", via: "TGFileDetailsIsLink"},
        isDisclosure: {from: "disclosure", via: "TGFileDetailsIsDisclosure"},
      }},
  },
};

export default (
  <Screen title={dto.fileTitle} tableStyle="grouped" fidelity="settings_grouped" rightItem={{busy: dto.busy}}>
    <Section header={{key: "Attachment.File"}}>
      <FlatList data={dto.infoRows} keyExtractor="identifier">
        <Cell title={item.title} detail={item.detail} />
      </FlatList>
    </Section>
    <Section id="actions">
      <FlatList data={dto.actionRows} keyExtractor="identifier">
        <Cell when={item.isLink} title={item.title} accessory="link" tone="normal" onPress={{select: true}} />
        <Cell when={item.isDisclosure} title={item.title} accessory="disclosure" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
