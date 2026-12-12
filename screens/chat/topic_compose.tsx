import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, TextInput, Component } from "uigen";

export const contract: ScreenContract = {
  content: {nameValue: "text", swatchRows: {list: "item"}},
  item: {selectedIndex: "int", colours: "object"},
  load: {bridge: "loadWithCompletion"},
  derived: {nameValue: {bridge: "nameValue", args: []}},
};

export default (
  <Screen title={{key: "CreateTopic.CreateTitle"}} tableStyle="grouped" fidelity="settings_grouped"
    rightItem={{title: {key: "Common.Create"}, onPress: delegate.create, bold: true}}>
    <Section>
      <TextInput focus={true} value={dto.nameValue} placeholder={{key: "CreateTopic.EnterTopicTitle"}} returns="done"
        onChangeText={delegate.nameChanged} />
    </Section>
    <Section>
      <FlatList data={dto.swatchRows} keyExtractor="selectedIndex">
        <Component data={{type: "TGTopicColourSwatchData", factory: "dataWithSelectedIndex:colours:changed:", args: [item.selectedIndex, item.colours]}}
          height={64} onChange={{change: true}} />
      </FlatList>
    </Section>
  </Screen>
);
