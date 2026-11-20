import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {permissions: {list: "item"}},
  item: {key: "text", title: "text"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadPermissions"}}},
  save: {bridge: "commit", args: [], success: {pop: true}, failure: {toast: {key: "Toast.CouldNotSavePermissions"}}},
  list: {items: "permissions", model: "NSDictionary", access: "dictionary", imports: ["TGGroupPermissionTitle.h"],
    fields: {key: {from: "key", via: "TGGroupPermissionKey"}, title: {from: "key", via: "TGGroupPermissionTitle"}}},
};

export default (
  <Screen title={{key: "GroupInfo.Permissions"}} tableStyle="grouped" fidelity="settings_grouped_lines"
    rightItem={{title: {key: "Common.Done"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section header={{key: "GroupInfo.Permissions.SectionTitle"}}>
      <FlatList data={dto.permissions} keyExtractor="key">
        <Cell title={item.title} accessory="switch" value={item.selected} onValueChange={{toggle: true}} />
      </FlatList>
    </Section>
  </Screen>
);
