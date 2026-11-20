#import "TGAppearanceRowFields.h"
#import "TGPreferenceFlags.h"
#import "TGStrings.h"
#import "TGTheme.h"

NSString *TGAppearanceRowIdentifier(id model) {
	id identifier = [model objectForKey:@"identifier"];
	return [identifier isKindOfClass:[NSString class]] ? identifier : @"";
}

NSString *TGAppearanceRowTitle(id model) {
	NSString *identifier = TGAppearanceRowIdentifier(model);
	if ([identifier isEqualToString:@"background.wallpaper"])
		return TGStr_Settings_ChatBackground();
	if ([identifier isEqualToString:@"message.text_size"])
		return TGStr_ChatSettings_TextSize();
	if ([identifier isEqualToString:@"message.stickers"])
		return TGStr_ChatSettings_StickersAndReactions();
	if ([identifier isEqualToString:@"chats.layout"])
		return TGStr_Settings_ChatList();
	if ([identifier isEqualToString:@"chats.stories"])
		return TGStr_Settings_ShowStories();
	if ([identifier isEqualToString:@"chats.saved_list"])
		return TGStr_Settings_SavedMessagesAsList();
	if ([identifier isEqualToString:@"chats.calls_tab"])
		return TGStr_CallSettings_TabIcon();
	return nil;
}

NSString *TGAppearanceRowDetail(id model) {
	NSString *identifier = TGAppearanceRowIdentifier(model);
	if ([identifier isEqualToString:@"background.wallpaper"])
		return [TGTheme shared].wallpaper ? TGStr_Wallpaper_Set() : TGStr_Stickers_SuggestNone();
	if ([identifier isEqualToString:@"message.text_size"])
		return [NSString stringWithFormat:@"%.0f %@", [TGTheme shared].messageFontSize, TGStr_ChatSettings_TextSizeUnits()];
	if ([identifier isEqualToString:@"chats.layout"])
		return [TGPreferenceFlags chatListLayoutTitle];
	return nil;
}

BOOL TGAppearanceRowValue(id model) {
	return [[model objectForKey:@"value"] boolValue];
}

BOOL TGAppearanceRowIsDisclosure(id model) {
	NSString *identifier = TGAppearanceRowIdentifier(model);
	return [identifier isEqualToString:@"background.wallpaper"] ||
		[identifier isEqualToString:@"message.text_size"] ||
		[identifier isEqualToString:@"message.stickers"] ||
		[identifier isEqualToString:@"chats.layout"];
}

BOOL TGAppearanceRowIsSwitch(id model) {
	NSString *identifier = TGAppearanceRowIdentifier(model);
	return [identifier isEqualToString:@"chats.stories"] ||
		[identifier isEqualToString:@"chats.saved_list"] ||
		[identifier isEqualToString:@"chats.calls_tab"];
}
