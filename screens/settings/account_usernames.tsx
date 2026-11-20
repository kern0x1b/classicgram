import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {active: {list: "item"}, disabled: {list: "item"}, activeHeader: "text", disabledHeader: "text", hasDisabled: "bool"},
  item: {username: "text", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {activeHeader: {bridge: "activeHeader", args: []}, disabledHeader: {bridge: "disabledHeader", args: []}, hasDisabled: {bridge: "hasDisabled", args: []}},
  lists: {
    active: {model: "NSString", access: "object", imports: ["TGAccountUsernameFields.h"],
      fields: {username: {from: "self", via: "TGUsernameName"}, title: {from: "self", via: "TGUsernameHandle"}}},
    disabled: {model: "NSString", access: "object", imports: ["TGAccountUsernameFields.h"],
      fields: {username: {from: "self", via: "TGUsernameName"}, title: {from: "self", via: "TGUsernameHandle"}}},
  },
};

export default (
  <Screen title={{key: "Username.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={dto.activeHeader} footer={{key: "Username.SectionActiveFooter"}}>
      <FlatList data={dto.active} keyExtractor="username">
        <Cell title={item.title} accessory="link" tone="accent" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section when={dto.hasDisabled} header={dto.disabledHeader} footer={{key: "Username.SectionDisabledFooter"}}>
      <FlatList data={dto.disabled} keyExtractor="username">
        <Cell title={item.title} accessory="link" tone="accent" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
