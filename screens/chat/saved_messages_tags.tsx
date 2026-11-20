import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {tags: {list: "item"}, screenTitle: "text", isLoading: "bool"},
  item: {key: "text", glyph: "text", glyphImage: "object", title: "text", subtitle: "text", badge: "text"},
  load: {bridge: "loadWithCompletion"},
  derived: {screenTitle: {bridge: "screenTitle", args: []}, isLoading: {bridge: "isLoading", args: []}},
  list: {items: "tags", model: "TGSavedMessagesTagRow", access: "object", imports: ["TGSavedMessagesTagRow.h", "TGSavedMessagesTagFields.h"],
    fields: {key: {from: "key"}, glyph: {from: "self", via: "TGSavedMessagesTagGlyph"}, glyphImage: {from: "self", via: "TGSavedMessagesTagGlyphImage"}, title: {from: "self", via: "TGSavedMessagesTagTitle"}, subtitle: {from: "self", via: "TGSavedMessagesTagSubtitle"}, badge: {from: "self", via: "TGSavedMessagesTagBadge"}}},
};

export default (
  <Screen title={dto.screenTitle} tableStyle="plain" fidelity="settings_grouped_lines"
    rightItem={{title: {key: "WebBrowser.Reload"}, onPress: delegate.reloadTags, bold: false}}>
    <Section status={{loading: {key: "Channel.NotificationLoading"}, loadingWhen: dto.isLoading, empty: {key: "SavedMessagesTags.TagASavedMessageWithA"}}}>
      <FlatList data={dto.tags} keyExtractor="key">
        <Component data={{type: "TGSavedMessagesTagData", factory: "dataWithGlyph:glyphImage:title:subtitle:badge:", args: [item.glyph, item.glyphImage, item.title, item.subtitle, item.badge]}} height={51} onPress={{select: true}} />
      </FlatList>
    </Section>
  </Screen>
);
