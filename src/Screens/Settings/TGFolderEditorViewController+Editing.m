#import "TGFolderEditorInternal.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGFlattenChatList.h"
#import "TGFolderChatPickerViewController.h"
#import "TGFolderIconController.h"
#import "TGFolderIconScreenBridge.h"
#import "TGFolderSupport.h"
#import "TGFriendlyError.h"
#import "TGClient+ChatList.h"
#import "TGFolderService.h"
#import "TGPremiumService.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGSettingsService.h"

@implementation TGFolderEditorViewController (Editing)

#pragma mark - draft

- (NSString *)trimmedTitle {
	return [self.draft.name.text.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)loadDraft {
	if (!self.folderId) {
		self.draft = TGChatFolderEmpty();
		self.draftLoaded = YES;
		[self showStatus:nil];
		[self refreshScreen];
		[self refreshDefaultIcon];
		return;
	}

	[self showStatus:TGStr_Channel_NotificationLoading()];
	__weak typeof(self) weakSelf = self;
	[TGFolderService folderWithId:self.folderId completion:^(TDChatFolder *folder, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !folder) {
			[strongSelf showStatus:TGStr_Folders_TheFolderCouldNotBeLoaded()];
			return;
		}
		strongSelf.draft = folder;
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
	self.draft = [self.draft withName:TGChatFolderNameForTitle(self.draft.name, title)];

	self.savingDraft = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGFolderService saveFolder:self.draft folderId:self.folderId completion:^(NSInteger savedId, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.savingDraft = NO;
		if (error) {
			if (!strongSelf.folderId && [strongSelf folderLimitReached]) {
				[TGFolderSupport showFolderLimitAlertForLimit:strongSelf.folderLimit];
				[strongSelf refreshScreen];
				return;
			}
			TGAlertView *alert = [[TGAlertView alloc]
					initWithTitle:TGStr_Folders_FolderNotSaved()
						  message:TGFriendlyErrorText(error.message, TGStr_Folders_TelegramRefusedThisFolderItMay())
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
	if (self.draft.icon.name.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFolderService defaultIconNameForFolder:self.draft completion:^(NSString *iconName, TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf || error || !iconName)
			return;
		if ([strongSelf.defaultIconName isEqualToString:iconName])
			return;
		strongSelf.defaultIconName = iconName;
		[strongSelf refreshScreen];
	}];
}

#pragma mark - folder limits

- (void)loadChosenChatLimit {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService effectivePremiumLimit:@"chatFolderChosenChatCount"
								  completion:^(NSInteger value, TDError *error) {
									  if (error == nil && value > 0)
										  weakSelf.chosenChatLimit = value;
								  }];
}

- (void)loadFolderLimit {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService effectivePremiumLimit:@"chatFolderCount"
								  completion:^(NSInteger value, TDError *error) {
									  if (weakSelf && error == nil && value > 0)
										  weakSelf.folderLimit = value;
								  }];
}

- (BOOL)folderLimitReached {
	NSArray *known = [TGSettingsService folders];
	NSInteger count = [known isKindOfClass:[NSArray class]] ? (NSInteger)known.count : 0;
	return self.folderLimit > 0 && count >= self.folderLimit;
}

#pragma mark - filters

- (NSArray *)includeKeys {
	return @[ @(TGChatFolderFlagIncludeContacts), @(TGChatFolderFlagIncludeNonContacts), @(TGChatFolderFlagIncludeGroups),
		@(TGChatFolderFlagIncludeChannels), @(TGChatFolderFlagIncludeBots) ];
}

- (NSArray *)includeTitles {
	return @[ TGStr_ChatListFolder_CategoryContacts(),
		TGStr_ChatListFolder_CategoryNonContacts(),
		TGStr_ChatListFolder_CategoryGroups(),
		TGStr_ChatListFolder_CategoryChannels(),
		TGStr_ChatListFolder_CategoryBots() ];
}

- (NSArray *)excludeKeys {
	return @[ @(TGChatFolderFlagExcludeMuted), @(TGChatFolderFlagExcludeRead), @(TGChatFolderFlagExcludeArchived) ];
}

- (NSArray *)excludeTitles {
	return @[ TGStr_ChatListFolder_CategoryMuted(),
		TGStr_ChatListFolder_CategoryRead(),
		TGStr_ChatListFolder_CategoryArchived() ];
}

- (BOOL)draftHasExcludeOrFilterSet {
	if (self.draft.excludedChatIds.count > 0)
		return YES;
	NSArray *keys = [[self includeKeys] arrayByAddingObjectsFromArray:[self excludeKeys]];
	for (NSNumber *key in keys)
		if (TGChatFolderFlag(self.draft, key.integerValue))
			return YES;
	return NO;
}

- (NSArray *)sectionRowsIncluding:(BOOL)included {
	__weak typeof(self) weakSelf = self;
	NSString *prefix = included ? @"include" : @"exclude";
	TGChatFolderChatIdsKey key = included ? TGChatFolderChatIdsIncluded : TGChatFolderChatIdsExcluded;
	NSArray *flags = included ? [self includeKeys] : [self excludeKeys];
	NSArray *titles = included ? [self includeTitles] : [self excludeTitles];
	NSMutableArray *rows = [NSMutableArray array];

	for (NSUInteger index = 0; index < flags.count; index++) {
		TGChatFolderFlagKey flag = [flags[index] integerValue];
		[rows addObject:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"%@.%ld", prefix, (long)flag]
													  title:titles[index]
														 on:TGChatFolderFlag(self.draft, flag)
													changed:^(BOOL on) {
														[weakSelf setFlag:flag on:on];
													}]];
	}

	NSArray *chatIds = TGChatFolderChatIds(self.draft, key);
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

- (void)setFlag:(TGChatFolderFlagKey)flag on:(BOOL)on {
	if (on && self.draft.isShareable) {
		[self showInviteLinkFiltersUnsupportedAlert];
		[self.tableView reloadData];
		return;
	}
	self.draft = TGChatFolderWithFlag(self.draft, flag, on);
	[self refreshDefaultIcon];
	[self refreshScreen];
}

- (void)removeChatId:(NSNumber *)chatId fromKey:(TGChatFolderChatIdsKey)key {
	NSMutableArray *chatIds = [TGChatFolderChatIds(self.draft, key) mutableCopy];
	[chatIds removeObject:chatId];
	self.draft = TGChatFolderWithChatIds(self.draft, key, chatIds);
	[self refreshScreen];
}

- (void)addChatsToKey:(TGChatFolderChatIdsKey)key included:(BOOL)included {
	if (!included && self.draft.isShareable) {
		[self showInviteLinkFiltersUnsupportedAlert];
		return;
	}
	[self.view endEditing:YES];
	[self pushPickerForKey:key title:(included ? TGStr_ChatList_AddChatsToFolder() : TGStr_ChatListFolder_ExcludeChatsTitle())];
}

- (void)nameChanged:(NSString *)text {
	self.draft = [self.draft withName:TGChatFolderNameForTitle(self.draft.name, text)];
	[self refreshScreen];
}

#pragma mark - pickers

- (void)pushPickerForKey:(TGChatFolderChatIdsKey)key title:(NSString *)title {
	__weak typeof(self) weakSelf = self;
	TGFolderChatPickerViewController *picker = [[TGFolderChatPickerViewController alloc]
			initWithTitle:title
				selection:TGChatFolderChatIds(self.draft, key)
					limit:self.chosenChatLimit
			   fixedChats:nil
			   completion:^(NSArray *chatIds) {
				   TGFolderEditorViewController *strongSelf = weakSelf;
				   if (!strongSelf)
					   return;
				   strongSelf.draft = TGChatFolderWithChatIds(strongSelf.draft, key, chatIds);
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
	for (NSArray<TDChat *> *pool in @[ [TGSettingsService chats] ?: @[], [TGSettingsService archivedChats] ?: @[] ]) {
		for (TDChat *chat in pool) {
			if (chat.identifier == identifier.longLongValue && chat.title.length)
				return chat.title;
		}
	}
	return TGStr_ChatList_UnnamedChat();
}

- (NSString *)iconDetail {
	NSString *icon = self.draft.icon.name;
	NSString *shown = icon.length ? icon : self.defaultIconName;
	if (!shown.length)
		return TGStr_UserInfo_NotificationsDefault();
	NSString *glyph = [TGFolderSupport glyphForIconName:shown];
	return glyph ? [NSString stringWithFormat:@"%@  %@", glyph, shown] : shown;
}

- (void)pushIconPicker {
	[self.view endEditing:YES];
	__weak typeof(self) weakSelf = self;
	TGFolderIconController *picker = [[TGFolderIconController alloc]
			initWithBridge:[[TGFolderIconScreenBridge alloc] initWithCurrentIcon:self.draft.icon.name ?: @""]];
	picker.onPick = ^(id<TGFolderIconItem> icon) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.draft = [strongSelf.draft withIcon:[[TDChatFolderIcon alloc] initWithName:icon.iconId ?: @""]];
		[strongSelf refreshScreen];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

#pragma mark - tag colour

- (NSInteger)draftColourId {
	NSInteger colourId = self.draft.colorId;
	return (colourId >= 0 && colourId < 7) ? colourId : -1;
}

- (void)selectColourId:(NSInteger)colourId {
	self.draft = [self.draft withColorId:(int32_t)colourId];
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
	[TGFolderSupport offerToLeaveChatsForFolder:identifier completion:^(NSArray *leaveChatIds, TDError *error) {
		if (error) {
			[TGFolderSupport showFolderErrorAlert:error];
			return;
		}
		[weakSelf finishDeletingFolder:identifier leavingChats:leaveChatIds];
	}];
}

- (void)finishDeletingFolder:(NSInteger)identifier leavingChats:(NSArray *)chatIds {
	__weak typeof(self) weakSelf = self;
	[TGFolderService deleteFolder:identifier leavingChats:chatIds completion:^(TDError *error) {
		TGFolderEditorViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGFolderSupport showFolderErrorAlert:error];
			return;
		}
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end
