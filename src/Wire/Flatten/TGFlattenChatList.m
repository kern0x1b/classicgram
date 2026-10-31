#import "TGFlattenChatList.h"
#import "TDLib.h"
#import "TGDecodeFault.h"

TDChatList *TGChatListToTD(TGChatListId list) {
	if (list == TGChatListArchive)
		return [[TDChatListArchive alloc] init];
	if (list == TGChatListMain)
		return [[TDChatListMain alloc] init];
	return [[TDChatListFolder alloc] initWithChatFolderId:(int32_t)list];
}

BOOL TGChatListIdFromTD(TDChatList *list, TGChatListId *listId) {
	switch (list.kind) {
		case TDChatListKindChatListMain:
			*listId = TGChatListMain;
			return YES;
		case TDChatListKindChatListArchive:
			*listId = TGChatListArchive;
			return YES;
		case TDChatListKindChatListFolder:
			*listId = (TGChatListId)((TDChatListFolder *)list).chatFolderId;
			return YES;
		case TDChatListKindUnknown:
			break;
	}
	[TGDecodeFault reportTypeName:@"TDChatList" source:TGDecodeSourceLocal reason:@"the chat list is missing or of an unknown kind"];
	return NO;
}

TDChatFolder *TGChatFolderEmpty(void) {
	NSDictionary *icon = @{@"@type": @"chatFolderIcon", @"name": @""};
	return [TDChatFolder objectWithJSON:@{@"@type": @"chatFolder", @"color_id": @(-1), @"icon": icon}];
}

TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *wireName, NSString *title) {
	NSString *text = title ?: @"";
	if ([wireName isKindOfClass:TDChatFolderName.class] && [wireName.text.text isEqualToString:text])
		return wireName;
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
	return [[TDChatFolderName alloc] initWithText:formatted animateCustomEmoji:NO];
}

BOOL TGChatFolderFlag(TDChatFolder *folder, NSString *key) {
	if ([key isEqualToString:@"excludeMuted"]) return folder.excludeMuted;
	if ([key isEqualToString:@"excludeRead"]) return folder.excludeRead;
	if ([key isEqualToString:@"excludeArchived"]) return folder.excludeArchived;
	if ([key isEqualToString:@"includeContacts"]) return folder.includeContacts;
	if ([key isEqualToString:@"includeNonContacts"]) return folder.includeNonContacts;
	if ([key isEqualToString:@"includeBots"]) return folder.includeBots;
	if ([key isEqualToString:@"includeGroups"]) return folder.includeGroups;
	if ([key isEqualToString:@"includeChannels"]) return folder.includeChannels;
	return NO;
}

TDChatFolder *TGChatFolderWithFlag(TDChatFolder *folder, NSString *key, BOOL on) {
	if ([key isEqualToString:@"excludeMuted"]) return [folder withExcludeMuted:on];
	if ([key isEqualToString:@"excludeRead"]) return [folder withExcludeRead:on];
	if ([key isEqualToString:@"excludeArchived"]) return [folder withExcludeArchived:on];
	if ([key isEqualToString:@"includeContacts"]) return [folder withIncludeContacts:on];
	if ([key isEqualToString:@"includeNonContacts"]) return [folder withIncludeNonContacts:on];
	if ([key isEqualToString:@"includeBots"]) return [folder withIncludeBots:on];
	if ([key isEqualToString:@"includeGroups"]) return [folder withIncludeGroups:on];
	if ([key isEqualToString:@"includeChannels"]) return [folder withIncludeChannels:on];
	return folder;
}

NSArray<NSNumber *> *TGChatFolderChatIds(TDChatFolder *folder, NSString *key) {
	if ([key isEqualToString:@"includedChatIds"]) return folder.includedChatIds;
	if ([key isEqualToString:@"excludedChatIds"]) return folder.excludedChatIds;
	return @[];
}

TDChatFolder *TGChatFolderWithChatIds(TDChatFolder *folder, NSString *key, NSArray<NSNumber *> *chatIds) {
	if ([key isEqualToString:@"includedChatIds"]) return [folder withIncludedChatIds:chatIds];
	if ([key isEqualToString:@"excludedChatIds"]) return [folder withExcludedChatIds:chatIds];
	return folder;
}
