import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {presets: {list: "item"}, topColor: "int", bottomColor: "int", rotation: "int"},
  item: {identifier: "text", title: "text", topColor: "int", bottomColor: "int"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    topColor: {bridge: "topColor", args: []},
    bottomColor: {bridge: "bottomColor", args: []},
    rotation: {bridge: "rotation", args: []},
  },
  list: {items: "presets", model: "NSDictionary", access: "dictionary", imports: ["TGWallpaperGradientFields.h", "TGWallpaperGradientPresetData.h", "TGWallpaperGradientHeaderData.h"],
    fields: {
      identifier: {from: "identifier", via: "TGWallpaperGradientIdentifier"},
      title: {from: "title", via: "TGWallpaperGradientTitle"},
      topColor: {from: "topColor", via: "TGWallpaperGradientTop"},
      bottomColor: {from: "bottomColor", via: "TGWallpaperGradientBottom"},
    }},
};

export default (
  <Screen title={{key: "Wallpaper.Gradient"}} tableStyle="grouped" fidelity="settings_grouped"
    tableHeader={{type: "TGWallpaperGradientHeaderData", factory: "dataWithTop:bottom:rotation:", args: [dto.topColor, dto.bottomColor, dto.rotation], height: 192}}>
    <Section>
      <FlatList data={dto.presets} keyExtractor="identifier">
        <Component data={{type: "TGWallpaperGradientPresetData", factory: "dataWithTitle:top:bottom:chosen:", args: [item.title, item.topColor, item.bottomColor, item.selected]}} height={44} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
