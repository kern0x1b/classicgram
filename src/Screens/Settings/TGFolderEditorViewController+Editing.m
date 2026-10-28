#import "TGFolderEditorInternal.h"
#import "TGFolderChatPickerViewController.h"
#import "TGFolderIconViewController.h"
#import "TGFolderSupport.h"
#import "TGFriendlyError.h"
#import "TGClient+ChatList.h"
#import "TGClient+Premium.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"

@implementation TGFolderEditorViewController (Editing)

#pragma mark - draft

- (NSString *)trimmedTitle {
	NSString *title = self.draft[@"title"];
	if (![title isKindOfClass:[NSString class]])
		return @"";
	return [title stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)loadDraft {
	if (!self.folderId) {
		self.draft = [NSMutableDictionary dictionary];
		self.draft[@"title"] = @"";
		self.draft[@"includedChatIds"] = [NSMutableArray array];
		self.draft[@"excludedChatIds"] = [NSMutableArray array];
		self.draftLoaded = YES;
		[self showStatus:nil];
		[self refreshScreen];
		[self refreshDefaultIcon];
		return;
	}

	[self showStatus:TGStr_Channel_NotificationLoading()];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] folderWithId:self.folderId completion:^(NSDictionary *definition) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![definition isKindOfClass:[NSDictionary class]] || definition.count == 0) {
			[strongSelf showStatus:TGStr_Folders_TheFolderCouldNotBeLoaded()];
			return;
		}
		strongSelf.draft = [definition mutableCopy];
		strongSelf.draft[@"includedChatIds"] =
			[strongSelf mutableIdsFrom:definition[@"includedChatIds"]];
		strongSelf.draft[@"excludedChatIds"] =
			[strongSelf mutableIdsFrom:definition[@"excludedChatIds"]];
		strongSelf.draftLoaded = YES;
		[strongSelf showStatus:nil];
		[strongSelf refreshScreen];
		[strongSelf refreshDefaultIcon];
	}];
}

- (void)commitDraft {
	if (!self.draftLoaded || self.savingDraft)
		return;
	NSString *title = [self trimmedTitle];
	if (title.length == 0)
		return;
	self.draft[@"title"] = title;

	NSMutableDictionary *payload = [self.draft mutableCopy];
	if (self.folderId)
		payload[@"id"] = @(self.folderId);
	else
		[payload removeObjectForKey:@"id"];

	self.savingDraft = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] saveFolder:payload completion:^(NSInteger savedId, NSString *errorMessage) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.savingDraft = NO;
		if (savedId == 0) {
			if (!strongSelf.folderId && [strongSelf folderLimitReached]) {
				[TGFolderSupport showFolderLimitAlertForLimit:strongSelf.folderLimit];
				[strongSelf refreshScreen];
				return;
			}
			TGAlertView *alert = [[TGAlertView alloc]
					initWithTitle:TGStr_Folders_FolderNotSaved()
						  message:TGFriendlyErrorText(errorMessage, TGStr_Folders_TelegramRefusedThisFolderItMay())
				cancelButtonTitle:TGStr_Common_OK()
					okButtonTitle:nil
				  completionBlock:nil];
			[alert show];
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

- (void)refreshDefaultIcon {
	if (!self.draftLoaded)
		return;
	NSString *icon = self.draft[@"icon"];
	if ([icon isKindOfClass:[NSString class]] && icon.length)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] defaultIconNameForFolder:self.draft completion:^(NSString *iconName) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf || ![iconName isKindOfClass:[NSString class]])
			return;
		if ([strongSelf.defaultIconName isEqualToString:iconName])
			return;
		strongSelf.defaultIconName = iconName;
		[strongSelf refreshScreen];
	}];
}

- (NSMutableArray *)mutableIdsFrom:(id)value {
	NSMutableArray *result = [NSMutableArray array];
	if ([value isKindOfClass:[NSArray class]]) {
		for (id entry in value) {
			if ([entry isKindOfClass:[NSNumber class]])
				[result addObject:entry];
		}
	}
	return result;
}

#pragma mark - folder limits

- (void)loadChosenChatLimit {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] effectivePremiumLimit:@"chatFolderChosenChatCount"
								  completion:^(NSInteger value, TDError *error) {
									  if (error == nil && value > 0)
										  weakSelf.chosenChatLimit = value;
								  }];
}

- (void)loadFolderLimit {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] effectivePremiumLimit:@"chatFolderCount"
								  completion:^(NSInteger value, TDError *error) {
									  if (weakSelf && error == nil && value > 0)
										  weakSelf.folderLimit = value;
								  }];
}

- (BOOL)folderLimitReached {
	NSArray *known = [TGClient shared].folders;
	NSInteger count = [known isKindOfClass:[NSArray class]] ? (NSInteger)known.count : 0;
	return self.folderLimit > 0 && count >= self.folderLimit;
}

#pragma mark - filters

- (NSArray *)includeKeys {
	return @[ @"includeContacts", @"includeNonContacts", @"includeGroups",
		@"includeChannels", @"includeBots" ];
}

- (NSArray *)includeTitles {
	return @[ TGStr_ChatListFolder_CategoryContacts(),
		TGStr_ChatListFolder_CategoryNonContacts(),
		TGStr_ChatListFolder_CategoryGroups(),
		TGStr_ChatListFolder_CategoryChannels(),
		TGStr_ChatListFolder_CategoryBots() ];
}

- (NSArray *)excludeKeys {
	return @[ @"excludeMuted", @"excludeRead", @"excludeArchived" ];
}

- (NSArray *)excludeTitles {
	return @[ TGStr_ChatListFolder_CategoryMuted(),
		TGStr_ChatListFolder_CategoryRead(),
		TGStr_ChatListFolder_CategoryArchived() ];
}

- (BOOL)draftHasExcludeOrFilterSet {
	NSArray *excludedChatIds = self.draft[@"excludedChatIds"];
	if ([excludedChatIds isKindOfClass:[NSArray class]] && excludedChatIds.count > 0)
		return YES;
	NSArray *keys = [[self includeKeys] arrayByAddingObjectsFromArray:[self excludeKeys]];
	for (NSString *key in keys)
		if ([self.draft[key] boolValue])
			return YES;
	return NO;
}

- (NSArray *)sectionRowsIncluding:(BOOL)included {
	__weak typeof(self) weakSelf = self;
	NSString *prefix = included ? @"include" : @"exclude";
	NSString *key = included ? @"includedChatIds" : @"excludedChatIds";
	NSArray *flags = included ? [self includeKeys] : [self excludeKeys];
	NSArray *titles = included ? [self includeTitles] : [self excludeTitles];
	NSMutableArray *rows = [NSMutableArray array];

	for (NSUInteger index = 0; index < flags.count; index++) {
		NSString *flag = flags[index];
		[rows addObject:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"%@.%@", prefix, flag]
													  title:titles[index]
														 on:[self.draft[flag] boolValue]
													changed:^(BOOL on) {
														[weakSelf setFlag:flag on:on];
													}]];
	}

	NSArray *chatIds = self.draft[key];
	for (NSNumber *chatId in chatIds) {
		TGTableRow *row = [TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"%@.chat.%@", prefix, chatId]
															title:[self titleForChatId:chatId]
														 subtitle:nil
														   chatId:chatId.longLongValue
														   action:nil];
		row.removeTitle = TGStr_ChatList_RemoveFolderAction();
		row.removeAction = ^{
			[weakSelf removeChatId:chatId fromKey:key];
		};
		[rows addObject:row];
	}

	[rows addObject:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"%@.add", prefix]
												  title:(included ? TGStr_ChatList_AddChatsToFolder() : TGStr_ChatListFolder_ExcludeChatsTitle())
												enabled:YES
												 action:^{
													 [weakSelf addChatsToKey:key included:included];
												 }]];
	return rows;
}

- (void)setFlag:(NSString *)flag on:(BOOL)on {
	if (on && [self.draft[@"isShareable"] boolValue]) {
		[self showInviteLinkFiltersUnsupportedAlert];
		[self.tableView reloadData];
		return;
	}
	self.draft[flag] = @(on);
	[self refreshDefaultIcon];
	[self refreshScreen];
}

- (void)removeChatId:(NSNumber *)chatId fromKey:(NSString *)key {
	[self.draft[key] removeObject:chatId];
	[self refreshScreen];
}

- (void)addChatsToKey:(NSString *)key included:(BOOL)included {
	if (!included && [self.draft[@"isShareable"] boolValue]) {
		[self showInviteLinkFiltersUnsupportedAlert];
		return;
	}
	[self.view endEditing:YES];
	[self pushPickerForKey:key title:(included ? TGStr_ChatList_AddChatsToFolder() : TGStr_ChatListFolder_ExcludeChatsTitle())];
}

- (void)nameChanged:(NSString *)text {
	self.draft[@"title"] = text ?: @"";
	[self refreshScreen];
}

#pragma mark - pickers

- (void)pushPickerForKey:(NSString *)key title:(NSString *)title {
	__weak typeof(self) weakSelf = self;
	TGFolderChatPickerViewController *picker = [[TGFolderChatPickerViewController alloc]
			initWithTitle:title
				selection:self.draft[key]
					limit:self.chosenChatLimit
			   fixedChats:nil
			   completion:^(NSArray *chatIds) {
				   TGFolderEditorViewController *strongSelf = weakSelf;
				   if (!strongSelf)
					   return;
				   strongSelf.draft[key] = [chatIds mutableCopy];
				   [strongSelf refreshDefaultIcon];
				   [strongSelf refreshScreen];
			   }];
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)pushChatPickerWithFixedChats:(NSArray *)chats
							selected:(NSArray *)selectedChatIds
							   title:(NSString *)title
						  completion:(void (^)(NSArray *chatIds))completion {
	TGFolderChatPickerViewController *picker = [[TGFolderChatPickerViewController alloc]
			initWithTitle:title
				selection:selectedChatIds
					limit:0
			   fixedChats:chats
			   completion:completion];
	[self.navigationController pushViewController:picker animated:YES];
}

- (NSString *)titleForChatId:(NSNumber *)identifier {
	NSArray *pools = @[ [TGClient shared].chats ?: @[], [TGClient shared].archivedChats ?: @[] ];
	for (NSArray *pool in pools) {
		if (![pool isKindOfClass:[NSArray class]])
			continue;
		for (NSDictionary *row in pool) {
			if (![row isKindOfClass:[NSDictionary class]])
				continue;
			if ([row[@"id"] isEqual:identifier]) {
				NSString *title = row[@"title"];
				if ([title isKindOfClass:[NSString class]] && title.length)
					return title;
			}
		}
	}
	return TGStr_ChatList_UnnamedChat();
}

- (NSString *)iconDetail {
	NSString *icon = self.draft[@"icon"];
	BOOL explicit = [icon isKindOfClass:[NSString class]] && icon.length;
	NSString *shown = explicit ? icon : self.defaultIconName;
	if (!shown.length)
		return TGStr_UserInfo_NotificationsDefault();
	NSString *glyph = [TGFolderSupport glyphForIconName:shown];
	return glyph ? [NSString stringWithFormat:@"%@  %@", glyph, shown] : shown;
}

- (void)pushIconPicker {
	[self.view endEditing:YES];
	NSString *icon = self.draft[@"icon"];
	__weak typeof(self) weakSelf = self;
	TGFolderIconViewController *picker = [[TGFolderIconViewController alloc]
			initWithCurrentIcon:[icon isKindOfClass:[NSString class]] ? icon : @""
					 completion:^(NSString *iconName) {
						 TGFolderEditorViewController *strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 strongSelf.draft[@"icon"] = iconName ?: @"";
						 [strongSelf refreshScreen];
					 }];
	[self.navigationController pushViewController:picker animated:YES];
}

#pragma mark - tag colour

- (NSInteger)draftColourId {
	NSNumber *value = self.draft[@"colorId"];
	if (![value isKindOfClass:[NSNumber class]])
		return -1;
	NSInteger colourId = value.integerValue;
	return (colourId >= 0 && colourId < 7) ? colourId : -1;
}

- (void)selectColourId:(NSInteger)colourId {
	self.draft[@"colorId"] = @(colourId);
	[self refreshScreen];
}

#pragma mark - deleting

- (void)confirmDeleteFolder {
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_ChatList_AlertDeleteFolderTitle()
				  message:TGStr_ChatList_RemoveFolderConfirmation()
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:@[ TGStr_Common_Delete() ]
		  completionBlock:^(bool okPressed) {
			  TGFolderEditorViewController *strongSelf = weakSelf;
			  if (!okPressed || !strongSelf)
				  return;
			  [strongSelf offerToLeaveChatsThenDelete];
		  }];
	[alert show];
}

- (void)offerToLeaveChatsThenDelete {
	NSInteger identifier = self.folderId;
	__weak typeof(self) weakSelf = self;
	[TGFolderSupport offerToLeaveChatsForFolder:identifier completion:^(NSArray *leaveChatIds) {
		[weakSelf finishDeletingFolder:identifier leavingChats:leaveChatIds];
	}];
}

- (void)finishDeletingFolder:(NSInteger)identifier leavingChats:(NSArray *)chatIds {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] deleteFolder:identifier leavingChats:chatIds completion:^(BOOL success, NSString *errorMessage) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!success) {
			TGAlertView *alert = [[TGAlertView alloc]
					initWithTitle:@""
						  message:TGFriendlyErrorText(errorMessage, TGStr_Login_UnknownError())
				cancelButtonTitle:TGStr_Common_OK()
					okButtonTitle:nil
				  completionBlock:nil];
			[alert show];
			return;
		}
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end
