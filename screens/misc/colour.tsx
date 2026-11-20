import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {accentRows: {list: "item"}, profileFooter: "text", profileRows: {list: "item"}, screenTitle: "text"},
  item: {identifier: "text", rgb: "int", title: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    profileFooter: {bridge: "profileFooter", args: []},
    screenTitle: {bridge: "screenTitle", args: []},
  },
  lists: {
    accentRows: {model: "NSDictionary", access: "dictionary", imports: ["TGColourFields.h", "TGColourSwatchRowData.h"],
      fields: {
        identifier: {from: "identifier", via: "TGColourIdentifier"},
        rgb: {from: "rgb", via: "TGColourRgb"},
        title: {from: "colorId", via: "TGColourTitle"},
      }},
    profileRows: {model: "NSDictionary", access: "dictionary", imports: ["TGColourFields.h", "TGColourSwatchRowData.h"],
      fields: {
        identifier: {from: "identifier", via: "TGColourIdentifier"},
        rgb: {from: "rgb", via: "TGColourRgb"},
        title: {from: "colorId", via: "TGColourTitle"},
      }},
  },
};

export default (
  <Screen title={dto.screenTitle} tableStyle="grouped" fidelity="settings_grouped">
    <Section header={{key: "Misc.NameColourSectionTitle"}}>
      <FlatList data={dto.accentRows} keyExtractor="identifier">
        <Component data={{type: "TGColourSwatchRowData", factory: "dataWithTitle:rgb:chosen:", args: [item.title, item.rgb, item.selected]}} height={44} onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Misc.ProfileColourSectionTitle"}} footer={dto.profileFooter}>
      <FlatList data={dto.profileRows} keyExtractor="identifier">
        <Component data={{type: "TGColourSwatchRowData", factory: "dataWithTitle:rgb:chosen:", args: [item.title, item.rgb, item.selected]}} height={44} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
