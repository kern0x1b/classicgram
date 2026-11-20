import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {
    chooserRows: {list: "item"},
    builtinRows: {list: "item"},
    accountRows: {list: "item"},
    accountFooter: "text"
  },
  item: {identifier: "text", title: "text", detail: "text", image: "object", value: "bool", isCustom: "bool", isColour: "bool", isGradient: "bool", isBlur: "bool", isRemove: "bool", isImage: "bool", isStatus: "bool"},
  load: {bridge: "loadWithCompletion"},
  derived: {accountFooter: {bridge: "accountFooter", args: []}},
  lists: {
    chooserRows: {model: "NSDictionary", access: "dictionary", imports: ["TGWallpaperFields.h"],
      fields: {identifier: {from: "identifier", via: "TGWallpaperIdentifier"}, title: {from: "self", via: "TGWallpaperTitle"}, detail: {from: "self", via: "TGWallpaperDetail"}, image: {from: "self", via: "TGWallpaperImage"}, value: {from: "self", via: "TGWallpaperValue"}, isCustom: {from: "self", via: "TGWallpaperIsCustom"}, isColour: {from: "self", via: "TGWallpaperIsColour"}, isGradient: {from: "self", via: "TGWallpaperIsGradient"}, isBlur: {from: "self", via: "TGWallpaperIsBlur"}, isRemove: {from: "self", via: "TGWallpaperIsRemove"}, isImage: {from: "self", via: "TGWallpaperIsImage"}, isStatus: {from: "self", via: "TGWallpaperIsStatus"}}},
    builtinRows: {model: "NSDictionary", access: "dictionary", imports: ["TGWallpaperFields.h"],
      fields: {identifier: {from: "identifier", via: "TGWallpaperIdentifier"}, title: {from: "self", via: "TGWallpaperTitle"}, detail: {from: "self", via: "TGWallpaperDetail"}, image: {from: "self", via: "TGWallpaperImage"}, value: {from: "self", via: "TGWallpaperValue"}, isCustom: {from: "self", via: "TGWallpaperIsCustom"}, isColour: {from: "self", via: "TGWallpaperIsColour"}, isGradient: {from: "self", via: "TGWallpaperIsGradient"}, isBlur: {from: "self", via: "TGWallpaperIsBlur"}, isRemove: {from: "self", via: "TGWallpaperIsRemove"}, isImage: {from: "self", via: "TGWallpaperIsImage"}, isStatus: {from: "self", via: "TGWallpaperIsStatus"}}},
    accountRows: {model: "NSDictionary", access: "dictionary", imports: ["TGWallpaperFields.h"],
      fields: {identifier: {from: "identifier", via: "TGWallpaperIdentifier"}, title: {from: "self", via: "TGWallpaperTitle"}, detail: {from: "self", via: "TGWallpaperDetail"}, image: {from: "self", via: "TGWallpaperImage"}, value: {from: "self", via: "TGWallpaperValue"}, isCustom: {from: "self", via: "TGWallpaperIsCustom"}, isColour: {from: "self", via: "TGWallpaperIsColour"}, isGradient: {from: "self", via: "TGWallpaperIsGradient"}, isBlur: {from: "self", via: "TGWallpaperIsBlur"}, isRemove: {from: "self", via: "TGWallpaperIsRemove"}, isImage: {from: "self", via: "TGWallpaperIsImage"}, isStatus: {from: "self", via: "TGWallpaperIsStatus"}}}
  },
};

export default (
  <Screen title={{key: "Wallpaper.Title"}} tableStyle="grouped" fidelity="settings_grouped">
    <Section footer={{key: "Wallpaper.BlurSectionFooter"}}>
      <FlatList data={dto.chooserRows} keyExtractor="identifier">
        <Cell id="chooser.custom" when={item.isCustom} title={item.title} detail={item.detail} accessory="disclosure" titleStyle="bold17" detailStyle="system" detailLines={1} onPress={{select: true}} />
        <Cell id="chooser.colour" when={item.isColour} title={item.title} detail={item.detail} accessory="disclosure" titleStyle="bold17" detailStyle="system" detailLines={1} onPress={{select: true}} />
        <Cell id="chooser.gradient" when={item.isGradient} title={item.title} detail={item.detail} accessory="disclosure" titleStyle="bold17" detailStyle="system" detailLines={1} onPress={{select: true}} />
        <Cell id="chooser.blur" when={item.isBlur} title={item.title} accessory="switch" value={item.value} titleStyle="bold17" onValueChange={delegate.changeWallpaperBlurred} />
        <Cell id="chooser.remove" when={item.isRemove} title={item.title} destructive onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section header={{key: "Wallpaper.BuiltInSection"}} footer={{key: "Wallpaper.BuiltInSectionFooter"}}>
      <FlatList data={dto.builtinRows} keyExtractor="identifier">
        <Cell when={item.isImage} title={item.title} subtitle={item.detail} image={item.image} accessory="checkmark" value={item.value} titleStyle="bold17" onPress={{select: true}} />
      </FlatList>
    </Section>
    <Section id="account" header={{key: "Wallpaper.FromYourAccountSection"}} footer={dto.accountFooter}>
      <FlatList data={dto.accountRows} keyExtractor="identifier">
        <Cell when={item.isStatus} title={item.title} titleStyle="regular15" tone="muted" />
        <Cell when={item.isImage} title={item.title} subtitle={item.detail} image={item.image} accessory="checkmark" value={item.value} titleStyle="bold17" onPress={{select: true}} onLongPress={{longPress: true}} />
      </FlatList>
    </Section>
    <Section footer={{key: "Wallpaper.ManageListSectionFooter"}}>
      <Cell id="reset" title={{key: "Wallpaper.ResetWallpapers"}} destructive onPress={delegate.confirmClearBackgroundList} />
    </Section>
  </Screen>
);
