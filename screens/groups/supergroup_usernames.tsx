import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    active: {list: "item"},
    disabled: {list: "item"},
    activeHeader: "text",
    disabledHeader: "text",
    hasDisabled: "bool",
  },
  item: {title: "text", detail: "text", position: "int"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    activeHeader: {bridge: "activeHeader", args: []},
    disabledHeader: {bridge: "disabledHeader", args: []},
    hasDisabled: {bridge: "hasDisabled", args: []},
  },
  lists: {
    active: {model: "NSDictionary", access: "dictionary", imports: ["TGSupergroupUsernameFields.h"],
      fields: {title: {from: "username", via: "TGSupergroupUsernameHandle"}, detail: {from: "editable", via: "TGSupergroupUsernameDetail"}, position: {position: true}}},
    disabled: {model: "NSDictionary", access: "dictionary", imports: ["TGSupergroupUsernameFields.h"],
      fields: {title: {from: "username", via: "TGSupergroupUsernameHandle"}, detail: {from: "editable", via: "TGSupergroupUsernameDetail"}, position: {position: true}}},
  },
};

export default (
  <Screen title={{key: "Username.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section id="active" header={dto.activeHeader} footer={{key: "Username.SupergroupActiveFooter"}}>
      <FlatList data={dto.active} keyExtractor="position">
        <Cell title={item.title} accessory="link" tone="normal" detail={item.detail} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="disabled" when={dto.hasDisabled} header={dto.disabledHeader} footer={{key: "Username.SectionDisabledFooter"}}>
      <FlatList data={dto.disabled} keyExtractor="position">
        <Cell title={item.title} accessory="link" tone="normal" detail={item.detail} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
