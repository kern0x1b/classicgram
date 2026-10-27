#import "TGFoldersViewController.h"
#import "TGFolderSupport.h"
#import "TGFriendlyError.h"
#import "TGFoldersInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+ChatList.h"
#import "TGClient+Premium.h"
#import "TGTheme.h"
#import "TGAlertView.h"

@implementation TGFoldersViewController (Editor)

#pragma mark - editor data

- (void)loadDraft {
	if (!self.folderId) {
		self.draft = [NSMutableDictionary dictionary];
		self.draft[@"title"] = @"";
		self.draft[@"includedChatIds"] = [NSMutableArray array];
		self.draft[@"excludedChatIds"] = [NSMutableArray array];
		self.draftLoaded = YES;
		[self showStatus:nil];
		[self.tableView reloadData];
		[self refreshDefaultIcon];
		[self refreshSaveButtonEnabled];
		return;
	}

	[self showStatus:TGStr_Channel_NotificationLoading()];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] folderWithId:self.folderId completion:^(NSDictionary *definition) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![definition isKindOfClass:[NSDictionary class]] || definition.count == 0) {
			strongSelf.draftFailed = YES;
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
		[strongSelf.tableView reloadData];
		[strongSelf refreshDefaultIcon];
		[strongSelf refreshSaveButtonEnabled];
	}];
}

- (void)refreshSaveButtonEnabled {
	UIButton *button = (UIButton *)self.navigationItem.rightBarButtonItem.customView;
	if (![button isKindOfClass:[UIButton class]])
		return;
	NSString *title = self.draft[@"title"];
	NSString *trimmed = [title isKindOfClass:[NSString class]]
		? [title stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
		: @"";
	button.enabled = trimmed.length > 0;
}

- (void)refreshDefaultIcon {
	if (!self.draftLoaded)
		return;
	NSString *icon = self.draft[@"icon"];
	if ([icon isKindOfClass:[NSString class]] && icon.length)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] defaultIconNameForFolder:self.draft completion:^(NSString *iconName) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || ![iconName isKindOfClass:[NSString class]])
			return;
		if ([strongSelf.defaultIconName isEqualToString:iconName])
			return;
		strongSelf.defaultIconName = iconName;
		if (strongSelf.tableView.numberOfSections > 0)
			[strongSelf.tableView reloadRowsAtIndexPaths:
					@[ [NSIndexPath indexPathForRow:1 inSection:0] ]
										withRowAnimation:UITableViewRowAnimationNone];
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

- (void)saveDraft {
	if (!self.draftLoaded || self.savingDraft)
		return;
	NSString *title = self.nameField.text ?: self.draft[@"title"];
	title = [title stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (title.length == 0)
		return;
	self.draft[@"title"] = title;

	NSMutableDictionary *payload = [self.draft mutableCopy];
	if (self.folderId)
		payload[@"id"] = @(self.folderId);
	else
		[payload removeObjectForKey:@"id"];

	self.savingDraft = YES;
	UIButton *saveButton = (UIButton *)self.navigationItem.rightBarButtonItem.customView;
	if ([saveButton isKindOfClass:[UIButton class]])
		saveButton.enabled = NO;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] saveFolder:payload completion:^(NSInteger savedId, NSString *errorMessage) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.savingDraft = NO;
		if (savedId == 0) {
			if (!strongSelf.folderId && [strongSelf folderLimitReached]) {
				[TGFolderSupport showFolderLimitAlertForLimit:strongSelf.folderLimit];
				[strongSelf refreshSaveButtonEnabled];
				return;
			}
			TGAlertView *alert = [[TGAlertView alloc]
					initWithTitle:TGStr_Folders_FolderNotSaved()
						  message:TGFriendlyErrorText(errorMessage, TGStr_Folders_TelegramRefusedThisFolderItMay())
				cancelButtonTitle:TGStr_Common_OK()
					okButtonTitle:nil
				  completionBlock:nil];
			[alert show];
			[strongSelf refreshSaveButtonEnabled];
			return;
		}
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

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

- (void)toggleChanged:(UISwitch *)sender {
	NSArray *keys = [[self includeKeys] arrayByAddingObjectsFromArray:[self excludeKeys]];
	if (sender.tag < 0 || sender.tag >= (NSInteger)keys.count)
		return;
	if (sender.on && [self.draft[@"isShareable"] boolValue]) {
		sender.on = NO;
		[self showInviteLinkFiltersUnsupportedAlert];
		return;
	}
	self.draft[keys[sender.tag]] = @(sender.on);
	[self refreshDefaultIcon];
}

- (void)nameChanged:(UITextField *)field {
	self.draft[@"title"] = field.text ?: @"";
	[self refreshSaveButtonEnabled];
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
	[field resignFirstResponder];
	return NO;
}

#pragma mark - folder limits

- (void)loadFolderLimit {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] effectivePremiumLimit:@"chatFolderCount"
								  completion:^(NSInteger value) {
									  typeof(self) strongSelf = weakSelf;
									  if (!strongSelf || value <= 0 || strongSelf.folderLimit == value)
										  return;
									  strongSelf.folderLimit = value;
									  [strongSelf.tableView reloadData];
								  }];
}

- (void)loadChosenChatLimit {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] effectivePremiumLimit:@"chatFolderChosenChatCount"
								  completion:^(NSInteger value) {
									  if (value > 0)
										  weakSelf.chosenChatLimit = value;
								  }];
}

- (BOOL)folderLimitReached {
	NSArray *known = [TGClient shared].folders;
	NSInteger count = [known isKindOfClass:[NSArray class]] ? (NSInteger)known.count : 0;
	return self.folderLimit > 0 && count >= self.folderLimit;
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
			  typeof(self) strongSelf = weakSelf;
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
		typeof(self) strongSelf = weakSelf;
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

#pragma mark - editing

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 3)
		return indexPath.row < (NSInteger)self.inviteLinks.count;
	if (indexPath.section == 1 || indexPath.section == 2) {
		BOOL included = (indexPath.section == 1);
		NSArray *keys = included ? [self includeKeys] : [self excludeKeys];
		NSArray *chatIds = self.draft[included ? @"includedChatIds" : @"excludedChatIds"];
		return indexPath.row >= (NSInteger)keys.count && indexPath.row < (NSInteger)(keys.count + chatIds.count);
	}
	return NO;
}

- (void)tableView:(UITableView *)tableView
	commitEditingStyle:(UITableViewCellEditingStyle)style
	 forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (style != UITableViewCellEditingStyleDelete)
		return;

	if (indexPath.section == 3) {
		[self deleteLinkAtIndex:indexPath.row];
		return;
	}

	BOOL included = (indexPath.section == 1);
	NSString *key = included ? @"includedChatIds" : @"excludedChatIds";
	NSArray *keys = included ? [self includeKeys] : [self excludeKeys];
	NSMutableArray *chatIds = self.draft[key];
	NSInteger index = indexPath.row - keys.count;
	if (index >= 0 && index < (NSInteger)chatIds.count) {
		[chatIds removeObjectAtIndex:index];
		[tableView deleteRowsAtIndexPaths:@[ indexPath ]
						 withRowAnimation:UITableViewRowAnimationFade];
	}
}

- (NSString *)tableView:(UITableView *)tableView
	titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 3)
		return TGStr_Common_Delete();
	return TGStr_ChatList_RemoveFolderAction();
}

@end
