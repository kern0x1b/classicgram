#import "TGClient+ChatManagement.h"
#import "TDError.h"
#import "TGChatListViewControllerInternal.h"
#import "RootViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGChatNotificationDraft.h"
#import "TGClient+Messages.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"

@implementation TGChatListViewController (Table)

#pragma mark - table

- (void)rowHeld:(UILongPressGestureRecognizer *)hold {
	if (hold.state != UIGestureRecognizerStateBegan)
		return;

	[self closeOpenSwipeCellAnimated:YES];
	NSIndexPath *path = [self.tableView indexPathForRowAtPoint:[hold locationInView:self.tableView]];
	if (!path)
		return;

	[self showActionsForChatAtIndexPath:path];
}

- (void)showActionsForChatAtIndexPath:(NSIndexPath *)path {
	if (self.searchResults || self.tableView.editing || self.multiSelecting)
		return;

	NSDictionary *chat = [self chatAtIndexPath:path];
	if (!chat)
		return;
	int64_t chatId = [chat[@"id"] longLongValue];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] chatMarkedAsUnread:chatId completion:^(BOOL marked, TDError *error) {
		BOOL known = error ? [[TGClient shared] isChatMarkedAsUnread:chatId] : marked;
		[weakSelf presentActionsForChatAtIndexPath:path chat:chatId markedUnread:known];
	}];
}

- (void)presentActionsForChatAtIndexPath:(NSIndexPath *)path chat:(int64_t)expected markedUnread:(BOOL)markedUnread {
	NSDictionary *held = [self chatAtIndexPath:path];
	if (!held || [held[@"id"] longLongValue] != expected)
		return;
	self.actionChat = held;

	BOOL pinned = self.showsArchive
		? [self.actionChat[@"isPinnedInArchive"] boolValue]
		: [self.actionChat[@"isPinned"] boolValue];
	BOOL muted = [self.actionChat[@"isMuted"] boolValue];
	BOOL unread = markedUnread || [self chatIsUnread:self.actionChat];
	self.actionChatUnread = unread;
	int64_t heldChatId = [self.actionChat[@"id"] longLongValue];
	if (muted)
		[self refreshMuteRemainingForChat:heldChatId];

	BOOL hasFolders = ([self folderList].count > 0);
	BOOL isGroup = [self.actionChat[@"isGroup"] boolValue];
	NSArray *items = [self rowActionItemsForChat:heldChatId
										  pinned:pinned
										   muted:muted
										  unread:unread
									  hasFolders:hasFolders
										   group:isGroup];
	self.rowActionKinds = [self rowActionKindsWithFolders:hasFolders];

	CGRect rect = [self.tableView rectForRowAtIndexPath:
			path];
	CGPoint where = [self.tableView convertPoint:
			CGPointMake(120, CGRectGetMaxY(rect) - 10)
										  toView:self.navigationController.view];

	self.menuPoint = where;
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.navigationController.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  [weakSelf runChatAction:choice];
				  }];
}

- (NSArray *)rowActionItemsForChat:(int64_t)chatId
							pinned:(BOOL)pinned
							 muted:(BOOL)muted
							unread:(BOOL)unread
						hasFolders:(BOOL)hasFolders
							 group:(BOOL)isGroup {
	NSMutableArray *items = [NSMutableArray array];
	[items addObject:@{@"title" : (pinned ? TGStr_ChatList_Context_Unpin() : TGStr_ChatList_Context_Pin()),
		@"icon" : (pinned ? @"unpin" : @"pin")}];
	[items addObject:@{@"title" : (unread ? TGStr_ChatList_Context_MarkAsRead() : TGStr_ChatList_Context_MarkAsUnread()),
		@"icon" : @"chat"}];
	[items addObject:@{@"title" : (muted ? [self unmuteTitleForChat:chatId] : TGStr_ChatList_Context_Mute()),
		@"icon" : (muted ? @"unmute" : @"mute")}];
	[items addObject:@{@"title" : TGStr_GroupInfo_Notifications(), @"icon" : @"mute"}];
	[items addObject:@{@"title" : (self.showsArchive ? TGStr_ChatList_Context_Unarchive() : TGStr_ChatList_Context_Archive()),
		@"icon" : (self.showsArchive ? @"unarchive" : @"archive")}];
	if (hasFolders)
		[items addObject:@{@"title" : TGStr_ChatList_Context_AddToFolder(), @"icon" : @"folder"}];
	[items addObject:@{@"title" : (isGroup ? TGStr_PeerInfo_AlertLeaveAction() : TGStr_Common_Delete()), @"icon" : @"delete", @"destructive" : @YES}];
	[items addObject:@{@"title" : TGStr_ChatList_Context_Select(), @"icon" : @"select"}];
	return items;
}

- (NSArray *)rowActionKindsWithFolders:(BOOL)hasFolders {
	NSMutableArray *kinds = [NSMutableArray arrayWithObjects:
			@"pin", @"read", @"mute", @"notify", @"archive", nil];
	if (hasFolders)
		[kinds addObject:@"folder"];
	[kinds addObject:@"delete"];
	[kinds addObject:@"select"];
	return kinds;
}

- (void)runChatAction:(NSInteger)choice {
	NSDictionary *chat = self.actionChat;
	int64_t chatId = [chat[@"id"] longLongValue];
	BOOL unread = self.actionChatUnread;
	if (choice < 0 || choice >= (NSInteger)self.rowActionKinds.count)
		return;
	NSString *kind = self.rowActionKinds[choice];

	if ([kind isEqualToString:@"pin"]) {
		BOOL currentlyPinned = self.showsArchive
			? [chat[@"isPinnedInArchive"] boolValue]
			: [chat[@"isPinned"] boolValue];
		[self pinChat:chatId pinned:!currentlyPinned];
	} else if ([kind isEqualToString:@"read"]) {
		[self setChat:chatId read:unread];
	} else if ([kind isEqualToString:@"mute"]) {
		if ([chat[@"isMuted"] boolValue]) {
			[self setChat:chatId muteForSeconds:0];
		} else {
			[self showMuteDurationsForChat:chatId];
			return;
		}
	} else if ([kind isEqualToString:@"notify"]) {
		[self showNotificationOptionsForChat:chatId];
		return;
	} else if ([kind isEqualToString:@"archive"]) {
		[self setChat:chatId archived:!self.showsArchive];
	} else if ([kind isEqualToString:@"folder"]) {
		[self showFoldersForChat:chatId];
		return;
	} else if ([kind isEqualToString:@"select"]) {
		[self beginMultiSelectWithChat:chatId];
		return;
	} else {
		[self confirmDeleteChat:chat];
	}
	self.actionChat = nil;
}

- (void)showFoldersForChat:(int64_t)chatId {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] listsToAddChat:chatId completion:^(NSArray *reply, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAllFoldersForChat:chatId];
			return;
		}
		NSMutableArray *items = [NSMutableArray array];
		NSMutableArray *ids = [NSMutableArray array];
		for (id entry in (TGReplyArray(reply) ?: @[])) {
			NSDictionary *list = TGReplyDictionary(entry);
			if (![list[@"list"] isKindOfClass:[NSNumber class]])
				continue;
			NSInteger listId = [list[@"list"] integerValue];
			if (listId == TGChatListMain || listId == TGChatListArchive)
				continue;
			[items addObject:@{@"title" : (TGReplyString(list[@"title"])
								?: TGStr_ChatListFolder_DefaultTitle()),
				@"icon" : @"folder"}];
			[ids addObject:@(listId)];
		}
		if (!items.count) {
			[strongSelf showAllFoldersForChat:chatId];
			return;
		}
		strongSelf.listsToAddIds = ids;

		[TGPopupMenu showItems:items atPoint:strongSelf.menuPoint inView:strongSelf.navigationController.view
					  onChoice:^(NSInteger choice, NSString *title) {
						  TGChatListViewController *innerSelf = weakSelf;
						  if (!innerSelf || choice < 0 || choice >= (NSInteger)innerSelf.listsToAddIds.count)
							  return;
						  NSInteger listId = [innerSelf.listsToAddIds[choice] integerValue];
						  [[TGClient shared] addChat:chatId toList:(TGChatListId)listId completion:^(TDError *error) {
							  TGChatListViewController *tail = weakSelf;
							  if (!tail)
								  return;
							  tail.actionChat = nil;
							  if (error) {
								  [TGSnackbar showInView:tail.navigationController.view
													text:TGStr_ChatList_Context_AddToFolderFailed()
												 seconds:2
												onCommit:nil];
								  return;
							  }
							  [tail reload];
						  }];
					  }];
	}];
}

- (void)showAllFoldersForChat:(int64_t)chatId {
	NSArray *folders = [self folderList];
	if (!folders.count) {
		[self openFolderManagement];
		return;
	}

	NSMutableArray *items = [NSMutableArray array];
	NSMutableArray *ids = [NSMutableArray array];
	for (id entry in folders) {
		NSDictionary *folder = TGReplyDictionary(entry);
		NSInteger listId = [folder[@"id"] integerValue];
		if (!listId)
			continue;
		[items addObject:@{@"title" : (TGReplyString(folder[@"title"])
							  ?: TGStr_ChatListFolder_DefaultTitle()),
			@"icon" : @"folder"}];
		[ids addObject:@(listId)];
	}
	if (!items.count) {
		[self openFolderManagement];
		return;
	}
	self.folderSheetItems = ids;

	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:self.menuPoint inView:self.navigationController.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  TGChatListViewController *strongSelf = weakSelf;
					  if (!strongSelf || choice < 0 || choice >= (NSInteger)strongSelf.folderSheetItems.count)
						  return;
					  [strongSelf toggleChat:chatId inFolder:[strongSelf.folderSheetItems[choice] integerValue]];
				  }];
}

- (void)toggleChat:(int64_t)chatId inFolder:(NSInteger)folderId {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] folderWithId:folderId completion:^(NSDictionary *reply, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		NSDictionary *folder = TGReplyDictionary(reply);
		if (!strongSelf || error || !folder)
			return;

		NSMutableDictionary *edited = [folder mutableCopy];
		NSMutableArray *included = [(TGReplyArray(folder[@"includedChatIds"]) ?: @[]) mutableCopy];
		NSMutableArray *excluded = [(TGReplyArray(folder[@"excludedChatIds"]) ?: @[]) mutableCopy];
		NSNumber *key = @(chatId);

		BOOL wasIn = NO;
		for (NSNumber *entry in [included copy]) {
			if ([entry longLongValue] == chatId) {
				wasIn = YES;
				[included removeObject:entry];
			}
		}
		for (NSNumber *entry in [excluded copy]) {
			if ([entry longLongValue] == chatId)
				[excluded removeObject:entry];
		}
		if (!wasIn)
			[included addObject:key];

		edited[@"includedChatIds"] = included;
		edited[@"excludedChatIds"] = excluded;
		[[TGClient shared] saveFolder:edited completion:^(NSInteger saved, TDError *error) {
			TGChatListViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (error)
				return;
			[innerSelf reload];
		}];
	}];
	self.actionChat = nil;
}

- (void)setChat:(int64_t)chatId read:(BOOL)read {
	[self.rowDetails removeObjectForKey:@(chatId)];
	[self.rowDetailsRequested removeObject:@(chatId)];
	__weak typeof(self) weakSelf = self;
	if (!read) {
		[[TGClient shared] setChat:chatId markedAsUnread:YES completion:^(TDError *error) {
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[TGSnackbar showInView:strongSelf.navigationController.view
								  text:TGStr_ChatList_Context_PinFailed()
							   seconds:2
							  onCommit:nil];
				return;
			}
			[strongSelf reload];
		}];
		return;
	}
	[[TGClient shared] readAllMentionsInChat:chatId];
	[[TGClient shared] readAllReactionsInChat:chatId];
	[[TGClient shared] readAllPollVotesInChat:chatId];
	[[TGClient shared] markChatAsRead:chatId completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_ChatList_Context_MarkAsReadFailed()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[strongSelf reload];
		if ([strongSelf.tabBarController isKindOfClass:[RootViewController class]])
			[(RootViewController *)strongSelf.tabBarController updateUnreadBadge];
	}];
}

- (BOOL)chatIsUnread:(NSDictionary *)chat {
	if ([chat[@"unread"] integerValue] > 0)
		return YES;
	if ([chat[@"markedUnread"] boolValue])
		return YES;
	return [[TGClient shared] isChatMarkedAsUnread:[chat[@"id"] longLongValue]];
}

- (void)showNotificationsAlertWithMessage:(NSString *)message {
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:TGStr_Notifications_Title()
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (NSArray *)notificationMenuKindsForChatMuted:(BOOL)muted usesDefault:(BOOL)usesDefault {
	NSMutableArray *kinds = [NSMutableArray array];
	[kinds addObject:(muted ? @"unmute" : @"mute")];
	[kinds addObject:@"preview"];
	if (!usesDefault)
		[kinds addObject:@"default"];
	return kinds;
}

- (NSArray *)notificationMenuItemsForChat:(int64_t)chatId
									muted:(BOOL)muted
								  preview:(BOOL)preview
							  usesDefault:(BOOL)usesDefault {
	NSMutableArray *items = [NSMutableArray array];
	[items addObject:@{@"title" : (muted ? [self unmuteTitleForChat:chatId] : TGStr_ChatList_Context_Mute()),
		@"icon" : (muted ? @"unmute" : @"mute")}];
	[items addObject:@{@"title" : (preview ? TGStr_Notification_Exceptions_PreviewAlwaysOff()
									: TGStr_Notification_Exceptions_PreviewAlwaysOn()),
		@"icon" : @"chat"}];
	if (!usesDefault)
		[items addObject:@{@"title" : TGStr_Notifications_ExceptionsResetToDefaults(), @"icon" : @"chat"}];
	return items;
}

- (void)togglePreviewForChat:(int64_t)chatId currentlyOn:(BOOL)preview {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] updateChat:chatId
						   edit:^(TGChatNotificationDraft *draft) {
							   draft.showPreview = !preview;
							   draft.useDefaultShowPreview = NO;
						   }
					   completion:^(TDError *error) {
						   TGChatListViewController *strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   strongSelf.actionChat = nil;
						   if (error) {
							   [strongSelf showNotificationsAlertWithMessage:TGStr_ChatList_SettingCouldNotBeChangedMessage()];
							   return;
						   }
						   [strongSelf reload];
					   }];
}

- (void)applyNotificationMenuKind:(NSString *)kind
						  forChat:(int64_t)chatId
						previewOn:(BOOL)preview {
	if ([kind isEqualToString:@"mute"]) {
		[self showMuteDurationsForChat:chatId];
		return;
	}
	if ([kind isEqualToString:@"unmute"]) {
		self.actionChat = nil;
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] setChat:chatId
					muteForSeconds:0
						completion:^(TDError *error) {
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showNotificationsAlertWithMessage:TGStr_ChatList_SettingCouldNotBeChangedMessage()];
				return;
			}
			[strongSelf.muteRemaining removeObjectForKey:@(chatId)];
			[strongSelf reload];
		}];
		return;
	}
	if ([kind isEqualToString:@"default"]) {
		self.actionChat = nil;
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] resetNotificationSettingsForChat:chatId
												  completion:^(TDError *error) {
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showNotificationsAlertWithMessage:TGStr_ChatList_SettingCouldNotBeChangedMessage()];
				return;
			}
			[strongSelf.muteRemaining removeObjectForKey:@(chatId)];
			[strongSelf reload];
		}];
		return;
	}
	[self togglePreviewForChat:chatId currentlyOn:preview];
}

- (void)showNotificationOptionsForChat:(int64_t)chatId {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] notificationSettingsForChat:chatId completion:^(TGChatNotificationDraft *draft, TDError *error) {
		(void)error;
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!draft) {
			[strongSelf showNotificationsAlertWithMessage:TGStr_ChatList_NotificationSettingsCouldNotBeReadMessage()];
			return;
		}

		BOOL muted = draft.muted;
		BOOL preview = draft.showPreview;
		BOOL usesDefault = draft.usesDefaultMuteAndPreview;
		strongSelf.muteRemaining[@(chatId)] = @(draft.muteFor);

		NSArray *items = [strongSelf notificationMenuItemsForChat:chatId muted:muted preview:preview usesDefault:usesDefault];
		NSArray *kinds = [strongSelf notificationMenuKindsForChatMuted:muted usesDefault:usesDefault];

		[TGPopupMenu showItems:items atPoint:strongSelf.menuPoint inView:strongSelf.navigationController.view
					  onChoice:^(NSInteger choice, NSString *title) {
						  TGChatListViewController *innerSelf = weakSelf;
						  if (!innerSelf || choice < 0 || choice >= (NSInteger)kinds.count)
							  return;
						  [innerSelf applyNotificationMenuKind:kinds[choice] forChat:chatId previewOn:preview];
					  }];
	}];
}

- (void)showMuteDurationsForChat:(int64_t)chatId {
	NSArray *items = @[
		@{@"title" : TGStr_Notification_Mute1h(), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Hours(8), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Days_2(), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Days(7), @"icon" : @"mute"},
		@{@"title" : TGStr_PeerInfo_MuteFor(), @"icon" : @"mute"},
		@{@"title" : TGStr_PeerInfo_MuteForever(), @"icon" : @"mute"},
	];
	NSArray *seconds = @[ @(3600), @(8 * 3600), @(2 * 24 * 3600), @(7 * 24 * 3600),
		@(-1), @(kNotificationMuteForever) ];

	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:self.menuPoint inView:self.navigationController.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  TGChatListViewController *strongSelf = weakSelf;
					  if (!strongSelf || choice < 0 || choice >= (NSInteger)seconds.count)
						  return;
					  NSInteger value = [seconds[choice] integerValue];
					  if (value < 0) {
						  [strongSelf askCustomMuteForChat:chatId];
						  return;
					  }
					  strongSelf.actionChat = nil;
					  [[TGClient shared] setChat:chatId
								  muteForSeconds:value
									  completion:^(TDError *error) {
						  TGChatListViewController *innerSelf = weakSelf;
						  if (!innerSelf)
							  return;
						  if (error) {
							  [innerSelf showNotificationsAlertWithMessage:TGStr_ChatList_SettingCouldNotBeChangedMessage()];
							  return;
						  }
						  innerSelf.muteRemaining[@(chatId)] = @(value);
						  [innerSelf reload];
					  }];
				  }];
}

- (void)askCustomMuteForChat:(int64_t)chatId {
	if (self.mutePickerPanel)
		return;
	self.chatPendingCustomMute = chatId;

	UIView *rootView = self.navigationController.view;
	CGRect b = rootView.bounds;
	CGFloat panelHeight = 260;
	UIView *panel = [[UIView alloc] initWithFrame:
			CGRectMake(0, b.size.height, b.size.width, panelHeight)];
	panel.backgroundColor = [UIColor colorWithWhite:0.85f alpha:1.0f];
	panel.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleTopMargin;

	UIToolbar *bar = [[UIToolbar alloc] initWithFrame:
			CGRectMake(0, 0, b.size.width, 44)];
	bar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	UIBarButtonItem *cancel = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
							 target:self
							 action:@selector(dismissMutePicker)];
	UIBarButtonItem *space = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
							 target:nil
							 action:nil];
	UIBarButtonItem *done = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemDone
							 target:self
							 action:@selector(commitMutePicker)];
	bar.items = @[ cancel, space, done ];
	[panel addSubview:bar];

	UIDatePicker *picker = [[UIDatePicker alloc] initWithFrame:
			CGRectMake(0, 44, b.size.width, panelHeight - 44)];
	picker.datePickerMode = UIDatePickerModeCountDownTimer;
	picker.minuteInterval = 5;
	picker.countDownDuration = 12 * 3600;
	picker.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[panel addSubview:picker];

	self.mutePicker = picker;
	self.mutePickerPanel = panel;

	[rootView addSubview:panel];
	[UIView animateWithDuration:0.25 animations:^{
		panel.frame = CGRectMake(0, b.size.height - panelHeight,
			b.size.width, panelHeight);
	}];
}

- (void)dismissMutePicker {
	UIView *panel = self.mutePickerPanel;
	self.chatPendingCustomMute = 0;
	if (!panel)
		return;
	self.mutePickerPanel = nil;
	self.mutePicker = nil;
	CGRect gone = panel.frame;
	gone.origin.y = panel.superview.bounds.size.height;
	[UIView animateWithDuration:0.25 animations:^{
		panel.frame = gone;
	} completion:^(BOOL finished) {
		[panel removeFromSuperview];
	}];
}

- (void)commitMutePicker {
	int64_t chatId = self.chatPendingCustomMute;
	NSInteger value = (NSInteger)self.mutePicker.countDownDuration;
	[self dismissMutePicker];
	if (!chatId || value <= 0)
		return;
	self.actionChat = nil;
	[self setChat:chatId muteForSeconds:value];
}

- (void)setChat:(int64_t)chatId muteForSeconds:(NSInteger)seconds {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setChat:chatId
				muteForSeconds:seconds
					completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showNotificationsAlertWithMessage:TGStr_ChatList_SettingCouldNotBeChangedMessage()];
			return;
		}
		if (seconds > 0)
			strongSelf.muteRemaining[@(chatId)] = @(seconds);
		else
			[strongSelf.muteRemaining removeObjectForKey:@(chatId)];
		[strongSelf reload];
	}];
}

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	if (alertView.tag == 21) {
		NSString *link = [[alertView textFieldAtIndex:0].text
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (link.length)
			[self checkFolderInviteLink:link];
		return;
	}
}

- (void)refreshMuteRemainingForChat:(int64_t)chatId {
	if (!chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] notificationSettingsForChat:chatId completion:^(TGChatNotificationDraft *draft, TDError *error) {
		(void)error;
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || !draft)
			return;
		strongSelf.muteRemaining[@(chatId)] = @(draft.muteFor);
	}];
}

- (NSString *)unmuteTitleForChat:(int64_t)chatId {
	return TGStr_ChatList_Context_Unmute();
}

- (void)setChat:(int64_t)chatId archived:(BOOL)archived {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] addChat:chatId
						toList:(archived ? TGChatListArchive : TGChatListMain)
		completion:^(TDError *error) {
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[TGSnackbar showInView:strongSelf.navigationController.view
								  text:TGStr_ChatList_Context_ArchiveFailed()
							   seconds:2
							  onCommit:nil];
				return;
			}
			[strongSelf reload];
			[strongSelf rebuildTableHeader];
		}];
}

- (NSInteger)pinnedChatCount {
	NSInteger count = 0;
	NSString *pinnedKey = self.showsArchive ? @"isPinnedInArchive" : @"isPinned";
	for (NSDictionary *chat in self.chats) {
		if ([chat[pinnedKey] boolValue])
			count++;
	}
	return count;
}

- (void)showChatPinLimitReachedAlert:(NSInteger)max {
	NSString *message = TGStr_Premium_MaxPinsFinalText([@(max) stringValue]);
	TGAlertView *alert = [[TGAlertView alloc]
		initWithTitle:TGStr_Premium_LimitReached()
			  message:message
	  cancelButtonTitle:TGStr_Common_OK()
			okButtonTitle:nil
		  completionBlock:nil];
	[alert show];
}

- (void)pinChat:(int64_t)chatId pinned:(BOOL)pinned {
	TGChatListId list = [self currentListId];
	if (pinned && (list == TGChatListMain || list == TGChatListArchive)) {
		NSInteger max = list == TGChatListArchive
			? [TGClient shared].pinnedArchivedChatCountMax
			: [TGClient shared].pinnedChatCountMax;
		if (max > 0 && [self pinnedChatCount] + 1 > max) {
			[self showChatPinLimitReachedAlert:max];
			return;
		}
	}
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setChat:chatId pinned:pinned inList:list completion:^(TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_ChatList_Context_PinFailed()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)confirmDeleteChat:(NSDictionary *)chat {
	int64_t chatId = [chat[@"id"] longLongValue];
	if (!chatId)
		return;

	if ([chat[@"isPrivate"] boolValue]) {
		self.chatPendingDeleteChoice = chat;
		NSString *name = chat[@"title"] ?: @"";
		NSInteger cancelIndex;
		UIActionSheet *sheet = [TGActionSheetIndexBuilder
					sheetWithTitle:nil
						  delegate:self
					   otherTitles:@[ TGStr_ChatList_DeleteForCurrentUser(),
						   TGStr_ChatList_DeleteForEveryone(name) ]
				  destructiveIndex:1
					   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:NULL
				 cancelButtonIndex:&cancelIndex];
		sheet.tag = 2;
		[self presentSheet:sheet];
		return;
	}

	[self beginDeletingChat:chatId revoke:NO];
}

- (void)runChatDeleteChoiceAtIndex:(NSInteger)index {
	NSDictionary *chat = self.chatPendingDeleteChoice;
	self.chatPendingDeleteChoice = nil;
	if (index < 0 || index > 1)
		return;
	int64_t chatId = [chat[@"id"] longLongValue];
	if (!chatId)
		return;
	[self beginDeletingChat:chatId revoke:(index == 1)];
}

- (void)beginDeletingChat:(int64_t)chatId revoke:(BOOL)revoke {
	NSNumber *pendingId = @(chatId);
	[self.chatsPendingDeletion addObject:pendingId];
	[self refreshScreen];

	BOOL isLeave = NO;
	for (NSDictionary *chat in self.chats) {
		if ([chat[@"id"] longLongValue] == chatId) {
			isLeave = [chat[@"isGroup"] boolValue];
			break;
		}
	}

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.navigationController.view
					  text:(isLeave
						  ? TGStr_Undo_ChatLeft()
						  : TGStr_Undo_ChatDeleted())
				   seconds:5
					  kind:TGSnackbarKindDestructiveUndo
				  onCommit:^{
					  [[TGClient shared] deleteChat:chatId revoke:revoke completion:^(TDError *error) {
						  TGChatListViewController *innerSelf = weakSelf;
						  if (!innerSelf)
							  return;
						  [innerSelf.chatsPendingDeletion removeObject:pendingId];
						  [innerSelf reload];
						  if (error) {
							  [TGSnackbar showInView:innerSelf.navigationController.view
												 text:TGStr_Login_UnknownError()
											  seconds:2
											 onCommit:nil];
						  }
					  }];
				  }];

	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatListViewController *strongSelf = weakSelf;
			if ([strongSelf.chatsPendingDeletion containsObject:pendingId]) {
				[strongSelf.chatsPendingDeletion removeObject:pendingId];
				[strongSelf refreshScreen];
			}
		});
}

@end
