import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {contacts: {list: "item"}},
  item: {userId: "int64", title: "text"},
  load: {bridge: "loadWithCompletion"},
  list: {items: "contacts", model: "TDUser", access: "object", imports: ["TDUser.h", "TGNewGroupMemberFields.h"],
    fields: {userId: {from: "identifier"}, title: {from: "self", via: "TGNewGroupMemberName"}}},
};

export default (
  <Screen title={{key: "Compose.NewGroup"}} tableStyle="plain" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.contacts} keyExtractor="userId">
        <Component data={{type: "TGNewGroupMemberData", factory: "dataWithTitle:selected:", args: [item.title, item.selected]}} height={51} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
