#import "TGFolderListRowFields.h"
#import "TGFolderService.h"
#import "TGFolderSupport.h"
#import "TGStrings.h"

NSString *TGFolderListRowKey(id model) {
	id key = [model objectForKey:@"key"];
	return [key isKindOfClass:[NSString class]] ? key : @"";
}

static NSString *TGFolderListFolderTitle(id model) {
	NSString *title = [model objectForKey:@"title"];
	if (![title isKindOfClass:[NSString class]] || !title.length)
		title = TGStr_ChatListFolder_DefaultTitle();
	NSString *glyph = [TGFolderSupport glyphForIconName:[model objectForKey:@"icon"]];
	return glyph.length ? [NSString stringWithFormat:@"%@  %@", glyph, title] : title;
}

NSString *TGFolderListRowTitle(id model) {
	NSString *key = TGFolderListRowKey(model);
	if ([key isEqualToString:@"all"])
		return TGStr_HashtagSearch_AllChats();
	if ([key isEqualToString:@"new"])
		return TGStr_ChatListFolderSettings_NewFolder();
	if ([key isEqualToString:@"tags"])
		return TGStr_Premium_FolderTags();
	if ([key hasPrefix:@"folder."] || [key hasPrefix:@"recommended."])
		return TGFolderListFolderTitle(model);
	return nil;
}

NSString *TGFolderListRowDetail(id model) {
	NSString *key = TGFolderListRowKey(model);
	if ([key hasPrefix:@"folder."]) {
		NSNumber *count = [model objectForKey:@"count"];
		return count ? TGStr_FolderLinkPreview_TextAddChatsCount(count.integerValue) : nil;
	}
	if ([key hasPrefix:@"recommended."])
		return TGStr_Contacts_AddContact();
	return nil;
}

BOOL TGFolderListRowValue(id model) {
	return [[model objectForKey:@"value"] boolValue];
}

BOOL TGFolderListRowIsAll(id model) {
	return [TGFolderListRowKey(model) isEqualToString:@"all"];
}

BOOL TGFolderListRowIsFolder(id model) {
	return [TGFolderListRowKey(model) hasPrefix:@"folder."];
}

BOOL TGFolderListRowIsNewFolder(id model) {
	return [TGFolderListRowKey(model) isEqualToString:@"new"];
}

BOOL TGFolderListRowIsTags(id model) {
	return [TGFolderListRowKey(model) isEqualToString:@"tags"];
}
