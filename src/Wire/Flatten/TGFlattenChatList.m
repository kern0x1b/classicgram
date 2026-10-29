#import "TGFlattenChatList.h"
#import "TDLib.h"

TDChatList *TGChatListToTD(TGChatListId list) {
	if (list == TGChatListArchive)
		return [[TDChatListArchive alloc] init];
	if (list == TGChatListMain)
		return [[TDChatListMain alloc] init];
	return [[TDChatListFolder alloc] initWithChatFolderId:(int32_t)list];
}

TGChatListId TGChatListIdFromTD(TDChatList *list) {
	switch (list.kind) {
		case TDChatListKindChatListArchive:
			return TGChatListArchive;
		case TDChatListKindChatListFolder:
			return (TGChatListId)((TDChatListFolder *)list).chatFolderId;
		default:
			return TGChatListMain;
	}
}

TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *wireName, NSString *title) {
	NSString *text = title ?: @"";
	if ([wireName isKindOfClass:TDChatFolderName.class] && [wireName.text.text isEqualToString:text])
		return wireName;
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
	return [[TDChatFolderName alloc] initWithText:formatted animateCustomEmoji:NO];
}

static NSString *TGChatFolderNameText(TDChatFolderName *name) {
	return name.text.text ?: @"";
}

NSDictionary *TGChatFolderRow(TDChatFolder *folder, NSNumber *folderId) {
	if (!folder)
		return nil;
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	if (folderId)
		row[@"id"] = folderId;
	row[@"title"] = TGChatFolderNameText(folder.name);
	if (folder.name)
		row[@"wireName"] = folder.name;
	row[@"icon"] = folder.icon.name ?: @"";
	row[@"colorId"] = @(folder.colorId);
	row[@"isShareable"] = @(folder.isShareable);
	row[@"pinnedChatIds"] = folder.pinnedChatIds;
	row[@"includedChatIds"] = folder.includedChatIds;
	row[@"excludedChatIds"] = folder.excludedChatIds;
	row[@"excludeMuted"] = @(folder.excludeMuted);
	row[@"excludeRead"] = @(folder.excludeRead);
	row[@"excludeArchived"] = @(folder.excludeArchived);
	row[@"includeContacts"] = @(folder.includeContacts);
	row[@"includeNonContacts"] = @(folder.includeNonContacts);
	row[@"includeBots"] = @(folder.includeBots);
	row[@"includeGroups"] = @(folder.includeGroups);
	row[@"includeChannels"] = @(folder.includeChannels);
	return row;
}
