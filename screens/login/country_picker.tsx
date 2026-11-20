import type { ScreenContract } from "uigen";
import { Screen, SearchBar, SectionList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {countries: {list: "item"}, indexTitles: "texts"},
  item: {identifier: "text", title: "text", code: "text", sectionTitle: "text", reservesIndex: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {indexTitles: {bridge: "indexTitles", args: []}},
  list: {items: "countries", model: "TGCountryRowModel", access: "object", imports: ["TGCountryRowModel.h"],
    fields: {identifier: {from: "identifier"}, title: {from: "title"}, code: {from: "code"}, sectionTitle: {from: "sectionTitle"}, reservesIndex: {from: "reservesIndex"}}},
};

export default (
  <Screen title={{key: "Login.SelectCountry.Title"}} tableStyle="plain" fidelity="settings_grouped"
    leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelPressed}} indexTitles={dto.indexTitles}>
    <SearchBar placeholder={{key: "Common.Search"}} onChangeText={delegate.applyQuery} />
    <SectionList data={dto.countries} keyExtractor="identifier" sectionExtractor="sectionTitle">
      <Component data={{type: "TGCountryPickerRowData", factory: "dataWithTitle:code:reservesIndex:", args: [item.title, item.code, item.reservesIndex]}} height={44} onPress={{select: true}} />
    </SectionList>
  </Screen>
);
