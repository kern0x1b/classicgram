import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {languages: {list: "item"}, showsTranslateButton: "bool"},
  item: {identifier: "text", title: "text", subtitle: "text", checked: "bool", removable: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {showsTranslateButton: {bridge: "showsTranslateButton", args: []}},
  list: {items: "languages", model: "TGLanguagePackRowModel", access: "object", imports: ["TGLanguagePackRowModel.h"],
    fields: {identifier: {from: "identifier"}, title: {from: "title"}, subtitle: {from: "subtitle"}, checked: {from: "checked"}, removable: {from: "removable"}}},
};

export default (
  <Screen title={{key: "Settings.AppLanguage"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "Translate.Languages.Translation"}} footer={{key: "Localization.InterfaceFooter"}}>
      <Cell title={{key: "Localization.ShowTranslate"}} accessory="switch" value={dto.showsTranslateButton} onValueChange={delegate.setShowsTranslateButton} />
    </Section>
    <Section header={{key: "Localization.InterfaceLanguage"}} footer={{key: "Localization.InterfaceFooter"}}
      status={{loading: {key: "Channel.NotificationLoading"}, failed: {key: "Localization.ListLoadFailed"}, empty: {key: "Localization.NoLanguagesAvailable"}}}>
      <FlatList data={dto.languages} keyExtractor="identifier">
        <Cell title={item.title} subtitle={item.subtitle} titleStyle="bold17"
          accessory="checkmark" value={item.checked} onPress={{select: true}}
          removeTitle={{key: "Common.Delete"}} onRemove={{remove: true}} removable={item.removable} />
      </FlatList>
    </Section>
  </Screen>
);
