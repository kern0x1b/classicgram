import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    backgroundRows: {list: "item"}, backgroundsFailed: "bool", backgroundsPending: "bool", blurred: "bool",
  },
  item: {identifier: "text", title: "text", image: "object", checked: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {
    backgroundsFailed: {bridge: "backgroundsFailed", args: []},
    backgroundsPending: {bridge: "backgroundsPending", args: []},
    blurred: {bridge: "blurred", args: []},
  },
  list: {items: "backgroundRows", model: "NSDictionary", access: "dictionary", imports: ["TGChatBackgroundFields.h"],
    fields: {
      identifier: {from: "identifier", via: "TGChatBackgroundIdentifier"},
      title: {from: "title", via: "TGChatBackgroundTitle"},
      image: {from: "image", via: "TGChatBackgroundImage"},
      checked: {from: "checked", via: "TGChatBackgroundChecked"},
    }},
};

export default (
  <Screen title={{key: "Wallpaper.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section id="custom" footer={{key: "Chat.WallpaperChatOnlyFooter"}}>
      <Cell id="set_custom" title={{key: "Wallpaper.SetCustomBackground"}} onPress={delegate.setCustomBackground} />
      <Cell id="reset" title={{key: "Business.Intro.ResetToDefault"}} onPress={delegate.resetBackground} />
      <Cell id="blur" title={{key: "Story.Editor.Blur.Title"}} accessory="switch" value={dto.blurred} onValueChange={delegate.setBlurred} />
    </Section>
    <Section id="backgrounds"
      status={{
        loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.backgroundsPending,
        failed: {key: "Wallpaper.ListLoadFailed"}, failedWhen: dto.backgroundsFailed,
        empty: {key: "Wallpaper.ListEmpty"},
      }}>
      <FlatList data={dto.backgroundRows} keyExtractor="identifier">
        <Cell title={item.title} image={item.image} accessory="checkmark" value={item.checked}
          titleStyle="system" onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
