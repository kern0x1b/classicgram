#import "TGAlertView.h"
#import "TDLib.h"
#import "TGChatManagementService.h"
#import "TGClient+ChatManagement.h"
#import "TGIcons.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListViewController+MultiSelect.h"
#import "TGClient+Notifications.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGLocalization.h"
#import "TGStrings.h"

typedef NS_ENUM(NSInteger, TGChatListBatchAction) {
	TGChatListBatchActionArchive,
	TGChatListBatchActionMute,
	TGChatListBatchActionRead,
	TGChatListBatchActionDelete,
};

@implementation TGChatListViewController (MultiSelect)

#pragma mark - multi-select

- (void)beginMultiSelectWithChat:(int64_t)chatId {
	if (!self.multiSelecting) {
		self.multiSelecting = YES;
		self.selectedChatIds = [NSMutableSet set];
		self.rightItemBeforeMultiSelect = self.navigationItem.rightBarButtonItem;
		self.leftItemBeforeMultiSelect = self.navigationItem.leftBarButtonItem;
		self.navigationItem.rightBarButtonItem = nil;
		self.navigationItem.leftBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Cancel() bold:NO
																			   target:self
																			   action:@selector(endMultiSelect)];
		[self buildBatchPanel];
	}
	if (chatId != 0)
		[self.selectedChatIds addObject:@(chatId)];
	[self updateMultiSelectChrome];
	[self refreshScreen];
}

- (void)endMultiSelect {
	self.multiSelecting = NO;
	self.selectedChatIds = nil;
	self.navigationItem.rightBarButtonItem = self.rightItemBeforeMultiSelect;
	self.navigationItem.leftBarButtonItem = self.leftItemBeforeMultiSelect;
	self.rightItemBeforeMultiSelect = nil;
	self.leftItemBeforeMultiSelect = nil;
	self.navigationItem.title = nil;
	UIView *panel = self.batchPanel;
	self.batchPanel = nil;
	self.tableView.contentInset = UIEdgeInsetsZero;
	self.tableView.scrollIndicatorInsets = UIEdgeInsetsZero;
	[UIView animateWithDuration:0.2 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ panel.alpha = 0.0f; }
		completion:^(BOOL finished) { [panel removeFromSuperview]; }];
	[self refreshScreen];
}

- (void)toggleMultiSelectForChat:(TDChat *)c {
	NSNumber *chatId = c ? @(c.identifier) : nil;
	if (!chatId || !chatId.longLongValue)
		return;

	if ([self.selectedChatIds containsObject:chatId])
		[self.selectedChatIds removeObject:chatId];
	else
		[self.selectedChatIds addObject:chatId];

	if (!self.selectedChatIds.count) {
		[self endMultiSelect];
		return;
	}
	[self updateMultiSelectChrome];
	[self refreshScreen];
}

- (void)updateMultiSelectChrome {
	self.navigationItem.title = TGStr_ChatList_SelectedChats(self.selectedChatIds.count);
}

- (void)buildBatchPanel {
	CGRect b = self.view.bounds;
	const CGFloat height = 44;
	UIView *panel = [[UIView alloc] initWithFrame:
			CGRectMake(0, b.size.height - height, b.size.width, height)];
	panel.backgroundColor = [[TGTheme shared] inputBarColour];
	panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;

	UIImage *bar = [UIImage imageNamed:@"ConversationActionBar"];
	if (bar) {
		UIImageView *plate = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, b.size.width, height)];
		plate.image = [bar stretchableImageWithLeftCapWidth:0 topCapHeight:0];
		plate.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		[panel addSubview:plate];
	}

	NSArray *titles = @[
		(self.showsArchive ? TGStr_ChatList_Context_Unarchive()
						   : TGStr_ChatList_Context_Archive()),
		TGStr_ChatList_Context_Mute(),
		TGStr_ChatList_Read(),
		TGStr_Common_Delete(),
	];
	CGFloat slice = b.size.width / titles.count;
	for (NSInteger i = 0; i < titles.count; i++) {
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.frame = CGRectMake(floor(slice * i), 0,
			floor(slice * (i + 1)) - floor(slice * i), height);
		button.titleLabel.font = [UIFont boldSystemFontOfSize:14];
		button.tag = (NSInteger)i;
		[button setTitle:titles[i] forState:UIControlStateNormal];
		BOOL destructive = (i == TGChatListBatchActionDelete);
		UIColor *ink = destructive
			? [UIColor colorWithRed:0.78f green:0.16f blue:0.13f alpha:1.0f]
			: [[TGTheme shared] accentColour];
		[button setTitleColor:ink forState:UIControlStateNormal];
		[button setTitleColor:[ink colorWithAlphaComponent:0.4f] forState:UIControlStateHighlighted];
		[button setTitleColor:[ink colorWithAlphaComponent:0.3f] forState:UIControlStateDisabled];
		[button addTarget:self action:@selector(batchButtonTapped:)
			forControlEvents:UIControlEventTouchUpInside];
		[panel addSubview:button];

		if (i > 0) {
			CGFloat retinaPixel = ([UIScreen mainScreen].scale > 1.5f) ? 0.5f : 1.0f;
			UIView *rule = [[UIView alloc] initWithFrame:
					CGRectMake(floor(slice * i), 7, retinaPixel, height - 14)];
			rule.backgroundColor = [[TGTheme shared] separatorColour];
			[panel addSubview:rule];
		}
	}

	panel.alpha = 0.0f;
	[self.view addSubview:panel];
	self.batchPanel = panel;
	self.tableView.contentInset = UIEdgeInsetsMake(0, 0, height, 0);
	self.tableView.scrollIndicatorInsets = self.tableView.contentInset;
	[UIView animateWithDuration:0.2 delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{ panel.alpha = 1.0f; }
					 completion:nil];
}

- (void)batchButtonTapped:(UIButton *)button {
	NSArray *ids = [self.selectedChatIds allObjects];
	if (!ids.count)
		return;
	switch ((TGChatListBatchAction)button.tag) {
		case TGChatListBatchActionArchive:
			[self archiveSelectedChats:ids];
			break;
		case TGChatListBatchActionMute:
			[self showBatchMuteDurations];
			break;
		case TGChatListBatchActionRead:
			[self markSelectedChatsRead:ids];
			break;
		case TGChatListBatchActionDelete:
			[self confirmDeleteSelectedChats:ids];
			break;
	}
}

- (void)archiveSelectedChats:(NSArray *)ids {
	BOOL archiving = !self.showsArchive;
	for (NSNumber *chatId in ids)
		[self setChat:[chatId longLongValue] archived:archiving];
	[self endMultiSelect];
}

- (void)markSelectedChatsRead:(NSArray *)ids {
	for (NSNumber *chatId in ids)
		[self setChat:[chatId longLongValue] read:YES];
	[self endMultiSelect];
}

- (void)showBatchMuteDurations {
	NSArray *items = @[
		@{@"title" : TGStr_Notification_Mute1h(), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Hours(8), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Days_2(), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Days(7), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Forever(), @"icon" : @"mute"},
	];
	NSArray *seconds = @[ @(3600), @(8 * 3600), @(2 * 24 * 3600), @(7 * 24 * 3600),
		@(kNotificationMuteForever) ];

	NSArray *ids = [self.selectedChatIds allObjects];
	CGPoint where = CGPointMake(CGRectGetMidX(self.view.bounds),
		CGRectGetMinY(self.batchPanel.frame));
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  TGChatListViewController *strongSelf = weakSelf;
					  if (!strongSelf || choice < 0 || choice >= (NSInteger)seconds.count)
						  return;
					  NSInteger value = [seconds[choice] integerValue];
					  [strongSelf endMultiSelect];
					  __block NSInteger remaining = (NSInteger)ids.count;
					  __block BOOL anyFailed = NO;
					  for (NSNumber *chatId in ids) {
						  [TGChatService setChat:[chatId longLongValue]
									  muteForSeconds:value
										  completion:^(TDError *error) {
											  TGChatListViewController *innerSelf = weakSelf;
											  if (error || !innerSelf)
											  	anyFailed = YES;
											  remaining--;
											  if (remaining > 0 || !innerSelf)
												  return;
											  [innerSelf reload];
											  if (anyFailed) {
												  [[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_MuteChats() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
											  }
										  }];
					  }
				  }];
}

- (void)confirmDeleteSelectedChats:(NSArray *)ids {
	NSString *text = TGStr_ChatList_DeletedChats(ids.count);
	[self.chatsPendingDeletion addObjectsFromArray:ids];
	[self endMultiSelect];
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.navigationController.view text:text seconds:5 kind:TGSnackbarKindDestructiveUndo onCommit:^{
		__block NSInteger remaining = (NSInteger)ids.count;
		__block BOOL anyFailed = NO;
		for (NSNumber *chatId in ids) {
			[TGChatManagementService deleteChat:[chatId longLongValue] revoke:NO completion:^(TDError *error) {
				TGChatListViewController *strongSelf = weakSelf;
				if (error)
					anyFailed = YES;
				remaining--;
				[strongSelf.chatsPendingDeletion removeObject:chatId];
				if (remaining > 0 || !strongSelf)
					return;
				[strongSelf reload];
				if (anyFailed) {
					[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_LeaveChats() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
				}
			}];
		}
	} onUndo:^{
		[weakSelf.chatsPendingDeletion minusSet:[NSSet setWithArray:ids]];
		[weakSelf refreshScreen];
	}];
}

@end
