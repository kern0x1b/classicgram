#import "TGFoldersViewController.h"
#import "TGFoldersInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

@implementation TGFoldersViewController (Table)

#pragma mark - table structure

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	if (!self.draftLoaded)
		return 0;
	return self.folderId ? 5 : 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0)
		return 3;
	if (section == 1)
		return [self includeKeys].count + [self.draft[@"includedChatIds"] count] + 1;
	if (section == 2)
		return [self excludeKeys].count + [self.draft[@"excludedChatIds"] count] + 1;
	if (section == 3)
		return self.inviteLinks.count + 1;
	return 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 3 && indexPath.row < (NSInteger)self.inviteLinks.count)
		return kChatRowHeight;
	return kRowHeight;
}

- (NSString *)captionForSection:(NSInteger)section {
	if (section == 1)
		return TGStr_ChatListFolder_IncludeSectionInfo();
	if (section == 2)
		return TGStr_ChatListFolder_ExcludeSectionInfo();
	if (section == 3)
		return TGStr_ChatListFolder_InviteLinksSectionInfo();
	return nil;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	NSString *caption = [self captionForSection:section];
	if (!caption)
		return section == 0 ? 12 : 20;
	return [[TGTheme shared] groupedCommentHeightForText:caption width:self.tableView.bounds.size.width];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	UIView *header = [[TGTheme shared] groupedCommentViewWithText:[self captionForSection:section]
															width:self.tableView.bounds.size.width];
	TGApplyRTLHeaderMirroring(header);
	return header;
}

#pragma mark - selection

- (void)tableView:(UITableView *)tableView
		  willDisplayCell:(UITableViewCell *)cell
	    forRowAtIndexPath:(NSIndexPath *)indexPath {
	TGApplyRTLCellMirroring(cell);
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];

	if (indexPath.section == 0 && indexPath.row == 1) {
		[self.nameField resignFirstResponder];
		[self pushIconPicker];
		return;
	}
	if (indexPath.section == 3) {
		[self.nameField resignFirstResponder];
		if (indexPath.row < (NSInteger)self.inviteLinks.count)
			[self openLinkActionsAtIndex:indexPath.row];
		else if ([self draftHasExcludeOrFilterSet])
			[self showInviteLinkFiltersUnsupportedAlert];
		else
			[self createInviteLink];
		return;
	}
	if (indexPath.section == 4) {
		[self confirmDeleteFolder];
		return;
	}
	if (indexPath.section == 1 || indexPath.section == 2) {
		BOOL included = (indexPath.section == 1);
		NSArray *keys = included ? [self includeKeys] : [self excludeKeys];
		NSArray *chatIds = self.draft[included ? @"includedChatIds" : @"excludedChatIds"];
		if (indexPath.row == (NSInteger)(keys.count + chatIds.count)) {
			[self.nameField resignFirstResponder];
			if (!included && [self.draft[@"isShareable"] boolValue]) {
				[self showInviteLinkFiltersUnsupportedAlert];
				return;
			}
			[self pushPickerForKey:(included ? @"includedChatIds" : @"excludedChatIds")
							 title:(included ? TGStr_ChatList_AddChatsToFolder()
											 : TGStr_ChatListFolder_ExcludeChatsTitle())];
		}
	}
}

@end
