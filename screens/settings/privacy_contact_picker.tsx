import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {contacts: {list: "item"}, screenTitle: "text"},
  item: {userId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}},
  list: {items: "contacts", model: "TDUser", access: "object", imports: ["TDUser.h", "TGPrivacyContactFields.h"],
    fields: {userId: {from: "identifier"}, title: {from: "self", via: "TGPrivacyContactName"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.contacts} keyExtractor="userId">
        <Component data={{type: "TGPrivacyContactPickerData", factory: "dataWithTitle:chosen:", args: [item.title, item.selected]}} height={44} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
