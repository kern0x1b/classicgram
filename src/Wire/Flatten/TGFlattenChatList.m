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
	return [[TDChatFolder alloc] initWithName:nil icon:[[TDChatFolderIcon alloc] initWithName:@""] colorId:-1 isShareable:NO pinnedChatIds:@[] includedChatIds:@[] excludedChatIds:@[] excludeMuted:NO excludeRead:NO excludeArchived:NO includeContacts:NO includeNonContacts:NO includeBots:NO includeGroups:NO includeChannels:NO];
}

TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *wireName, NSString *title) {
	NSString *text = title ?: @"";
	if ([wireName isKindOfClass:TDChatFolderName.class] && [wireName.text.text isEqualToString:text])
		return wireName;
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
	return [[TDChatFolderName alloc] initWithText:formatted animateCustomEmoji:NO];
}

BOOL TGChatFolderFlag(TDChatFolder *folder, TGChatFolderFlagKey key) {
	switch (key) {
		case TGChatFolderFlagExcludeMuted:
			return folder.excludeMuted;
		case TGChatFolderFlagExcludeRead:
			return folder.excludeRead;
		case TGChatFolderFlagExcludeArchived:
			return folder.excludeArchived;
		case TGChatFolderFlagIncludeContacts:
			return folder.includeContacts;
		case TGChatFolderFlagIncludeNonContacts:
			return folder.includeNonContacts;
		case TGChatFolderFlagIncludeBots:
			return folder.includeBots;
		case TGChatFolderFlagIncludeGroups:
			return folder.includeGroups;
		case TGChatFolderFlagIncludeChannels:
			return folder.includeChannels;
	}
	[TGDecodeFault reportTypeName:@"TDChatFolder" source:TGDecodeSourceLocal reason:@"folder flag key is outside its enum"];
	return NO;
}

TDChatFolder *TGChatFolderWithFlag(TDChatFolder *folder, TGChatFolderFlagKey key, BOOL on) {
	switch (key) {
		case TGChatFolderFlagExcludeMuted:
			return [folder withExcludeMuted:on];
		case TGChatFolderFlagExcludeRead:
			return [folder withExcludeRead:on];
		case TGChatFolderFlagExcludeArchived:
			return [folder withExcludeArchived:on];
		case TGChatFolderFlagIncludeContacts:
			return [folder withIncludeContacts:on];
		case TGChatFolderFlagIncludeNonContacts:
			return [folder withIncludeNonContacts:on];
		case TGChatFolderFlagIncludeBots:
			return [folder withIncludeBots:on];
		case TGChatFolderFlagIncludeGroups:
			return [folder withIncludeGroups:on];
		case TGChatFolderFlagIncludeChannels:
			return [folder withIncludeChannels:on];
	}
	[TGDecodeFault reportTypeName:@"TDChatFolder" source:TGDecodeSourceLocal reason:@"folder flag key is outside its enum"];
	return folder;
}

NSArray<NSNumber *> *TGChatFolderChatIds(TDChatFolder *folder, TGChatFolderChatIdsKey key) {
	switch (key) {
		case TGChatFolderChatIdsIncluded:
			return folder.includedChatIds;
		case TGChatFolderChatIdsExcluded:
			return folder.excludedChatIds;
	}
	[TGDecodeFault reportTypeName:@"TDChatFolder" source:TGDecodeSourceLocal reason:@"folder chat ids key is outside its enum"];
	return @[];
}

TDChatFolder *TGChatFolderWithChatIds(TDChatFolder *folder, TGChatFolderChatIdsKey key, NSArray<NSNumber *> *chatIds) {
	switch (key) {
		case TGChatFolderChatIdsIncluded:
			return [folder withIncludedChatIds:chatIds];
		case TGChatFolderChatIdsExcluded:
			return [folder withExcludedChatIds:chatIds];
	}
	[TGDecodeFault reportTypeName:@"TDChatFolder" source:TGDecodeSourceLocal reason:@"folder chat ids key is outside its enum"];
	return folder;
}
