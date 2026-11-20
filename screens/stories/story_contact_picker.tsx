import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {contacts: {list: "item"}, pickerTitle: "text"},
  item: {contactId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {pickerTitle: {bridge: "pickerTitle", args: []}},
  list: {items: "contacts", model: "TDUser", access: "object", imports: ["TDUser.h", "TGStoryContactFields.h"],
    fields: {contactId: {from: "identifier"}, title: {from: "self", via: "TGStoryContactName"}}},
};

export default (
  <Screen title={dto.pickerTitle} tableStyle="plain" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPicker}}
    rightItem={{title: {key: "Common.Done"}, onPress: delegate.donePicker}}>
    <Section>
      <FlatList data={dto.contacts} keyExtractor="contactId">
        <Cell title={item.title} accessory="checkmark" value={item.selected} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
