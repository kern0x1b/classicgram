#import "TGTopicsViewControllerInternal.h"
#import "TDError.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Forums.h"
#import "TGClient+Notifications.h"

@implementation TGTopicsViewController (TopicActions)

- (int32_t)topicIdOf:(NSDictionary *)topic {
	int32_t topicId = (int32_t)TGTopicInteger(topic, @"topicId");
	if (topicId == 0)
		topicId = (int32_t)TGTopicLongLong(topic, @"threadId");
	return topicId;
}

- (void)showError:(NSString *)message {
	[[[UIAlertView alloc] initWithTitle:nil message:message delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (BOOL)topicIsMuted:(NSDictionary *)topic {
	return TGTopicInteger(topic, @"muteFor") > 0;
}

- (NSInteger)pinnedCount {
	NSInteger count = 0;
	for (NSDictionary *topic in self.topics) {
		if (TGTopicFlag(topic, @"isPinned"))
			count++;
		else
			break;
	}
	return count;
}

- (void)showMenuForTopic:(NSDictionary *)topic topicId:(int32_t)topicId {
	if (self.reordering)
		return;

	CGPoint where = CGPointZero;
	BOOL anchored = NO;
	for (UITableViewCell *cell in self.tableView.visibleCells) {
		if (![cell isKindOfClass:[TGTopicCell class]] || ((TGTopicCell *)cell).topicId != topicId)
			continue;
		where = [self.tableView convertPoint:
				CGPointMake(120, CGRectGetMaxY(cell.frame) - 10)
									  toView:self.navigationController.view];
		anchored = YES;
	}
	if (!anchored)
		return;

	self.actionTopic = topic;
	self.menuPoint = where;

	NSMutableArray *items = [NSMutableArray array];
	NSMutableArray *keys = [NSMutableArray array];
	[self appendMenuItemsForTopic:topic intoItems:items keys:keys];

	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.navigationController.view
				  onChoice:^(NSInteger choice, NSString *title) {
					  if (choice < 0 || choice >= (NSInteger)keys.count)
						  return;
					  [weakSelf runTopicAction:keys[choice]];
				  }];
}

- (void)appendMenuItemsForTopic:(NSDictionary *)t
					  intoItems:(NSMutableArray *)items
						   keys:(NSMutableArray *)keys {
	BOOL general = TGTopicFlag(t, @"isGeneral");
	BOOL closed = TGTopicFlag(t, @"isClosed");
	BOOL pinned = TGTopicFlag(t, @"isPinned");
	BOOL hidden = TGTopicFlag(t, @"isHidden");

	BOOL canEdit = [self canEditTopic:t];

	if (!general && canEdit) {
		[items addObject:@{@"title" : TGStr_Common_Edit(), @"icon" : @"edit"}];
		[keys addObject:@"edit"];
	}
	if (self.canManageTopics) {
		[items addObject:@{@"title" : (pinned ? TGStr_ChatList_Context_Unpin() : TGStr_ChatList_Context_Pin()),
			@"icon" : (pinned ? @"unpin" : @"pin")}];
		[keys addObject:@"pin"];
	}

	if (!general && canEdit) {
		[items addObject:@{@"title" : (closed ? TGStr_ChatList_Context_ReopenTopic() : TGStr_ChatList_Context_CloseTopic()),
			@"icon" : (closed ? @"unmute" : @"mute")}];
		[keys addObject:@"close"];
	}
	if (general && self.canManageTopics) {
		[items addObject:@{@"title" : (hidden ? TGStr_ChatList_ThreadUnhideAction() : TGStr_ChatList_ThreadHideAction()),
			@"icon" : (hidden ? @"unmute" : @"mute")}];
		[keys addObject:@"hide"];
	}

	BOOL muted = [self topicIsMuted:t];
	[items addObject:@{@"title" : (muted ? TGStr_ChatList_Context_Unmute() : TGStr_ChatList_Context_Mute()),
		@"icon" : (muted ? @"unmute" : @"mute")}];
	[keys addObject:@"mute"];

	if (TGTopicInteger(t, @"unread") > 0 || TGTopicInteger(t, @"unreadMentions") > 0 || TGTopicInteger(t, @"unreadReactions") > 0) {
		[items addObject:@{@"title" : TGStr_ChatList_Context_MarkAsRead(), @"icon" : @"unmute"}];
		[keys addObject:@"read"];
	}

	[items addObject:@{@"title" : TGStr_Conversation_ContextMenuCopyLink(), @"icon" : @"copy"}];
	[keys addObject:@"link"];

	[items addObject:@{@"title" : TGStr_Topics_TopicInfo(), @"icon" : @"more"}];
	[keys addObject:@"info"];

	if (pinned && !self.searchResults && self.canManageTopics && [self pinnedCount] > 1) {
		[items addObject:@{@"title" : TGStr_Chat_InlineTopicMenu_Reorder(), @"icon" : @"pin"}];
		[keys addObject:@"reorder"];
	}

	if (!general && [self canDeleteTopic:t]) {
		[items addObject:@{@"title" : TGStr_Common_Delete(),
			@"icon" : @"delete",
			@"destructive" : @YES}];
		[keys addObject:@"delete"];
	}
}

- (void)runTopicAction:(NSString *)key {
	NSDictionary *t = self.actionTopic;
	if (!t)
		return;

	int32_t topicId = [self topicIdOf:t];

	if ([key isEqualToString:@"edit"]) {
		[self askTopicNameForEdit:t];
		return;
	}

	if ([key isEqualToString:@"info"]) {
		[self openTopicInfoForTopic:t topicId:topicId];
		return;
	}

	if ([key isEqualToString:@"pin"]) {
		[self setTopic:topicId pinned:!TGTopicFlag(t, @"isPinned")];
	} else if ([key isEqualToString:@"close"]) {
		[self setTopic:topicId closed:!TGTopicFlag(t, @"isClosed")];
	} else if ([key isEqualToString:@"mute"]) {
		if ([self topicIsMuted:t]) {
			[self unmuteTopic:topicId];
		} else {
			[self showMuteDurationsForTopic:topicId];
			return;
		}
	} else if ([key isEqualToString:@"read"]) {
		[self markTopicRead:topicId];
	} else if ([key isEqualToString:@"link"]) {
		[self copyLinkForTopic:topicId];
	} else if ([key isEqualToString:@"reorder"]) {
		[self beginReordering];
		return;
	} else if ([key isEqualToString:@"delete"]) {
		[self confirmDeleteTopic:t];
		return;
	} else if ([key isEqualToString:@"hide"]) {
		[self setGeneralTopicHidden:!TGTopicFlag(t, @"isHidden")];
	}

	self.actionTopic = nil;
}

- (void)openTopicInfoForTopic:(NSDictionary *)t topicId:(int32_t)topicId {
	self.actionTopic = nil;
	if (topicId == 0) {
		[self showError:TGStr_Topics_CouldNotLoad()];
		return;
	}
	TGTopicInfoController *info = [[TGTopicInfoController alloc] init];
	info.chatId = self.chatId;
	info.topicId = topicId;
	info.topicName = TGTopicString(t, @"name");
	info.canPinMessages = self.canPinMessages;
	[self.navigationController pushViewController:info animated:YES];
}

- (void)showPinLimitReachedAlert {
	NSInteger max = [TGClient shared].pinnedForumTopicCountMax;
	NSString *message = TGStr_ChatList_MaxThreadPinsFinalText(max);
	TGAlertView *alert = [[TGAlertView alloc]
		initWithTitle:TGStr_Premium_LimitReached()
			  message:message
	  cancelButtonTitle:TGStr_Common_OK()
			okButtonTitle:nil
		  completionBlock:nil];
	[alert show];
}

- (void)setTopic:(int32_t)topicId pinned:(BOOL)pin {
	if (pin && [self pinnedCount] + 1 > [TGClient shared].pinnedForumTopicCountMax) {
		[self showPinLimitReachedAlert];
		return;
	}
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client setForumTopicInChat:self.chatId topic:topicId pinned:pin completion:^(TDError *error) {
		if (error)
			[weakSelf showError:pin ? TGStr_Topics_CouldNotPin() : TGStr_Topics_CouldNotUnpin()];
		[weakSelf loadFirstPage];
	}];
}

- (void)setTopic:(int32_t)topicId closed:(BOOL)close {
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client setForumTopicInChat:self.chatId topic:topicId closed:close completion:^(TDError *error) {
		if (error)
			[weakSelf showError:close ? TGStr_Topics_CouldNotClose() : TGStr_Topics_CouldNotReopen()];
		[weakSelf loadFirstPage];
	}];
}

- (void)unmuteTopic:(int32_t)topicId {
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client setForumTopicInChat:self.chatId topic:topicId mutedFor:0 completion:^(TDError *error) {
		if (error)
			[weakSelf showError:TGStr_Topics_CouldNotUnmute()];
		[weakSelf loadFirstPage];
	}];
}

- (void)markTopicRead:(int32_t)topicId {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] markForumTopicReadInChat:self.chatId topic:topicId
									 completion:^(TDError *error) {
										 if (error)
											 [weakSelf showError:TGStr_Topics_CouldNotMarkRead()];
										 [weakSelf loadFirstPage];
									 }];
}

- (void)copyLinkForTopic:(int32_t)topicId {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] forumTopicLinkInChat:self.chatId topic:topicId
								 completion:^(NSString *link, TDError *error) {
									 if (error)
										 [weakSelf showError:TGStr_Topics_CouldNotGetLink()];
									 else
										 [UIPasteboard generalPasteboard].string = link;
								 }];
}

- (void)setGeneralTopicHidden:(BOOL)hide {
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client setGeneralForumTopicInChat:self.chatId hidden:hide completion:^(TDError *error) {
		if (error)
			[weakSelf showError:hide ? TGStr_Topics_CouldNotHideGeneral() : TGStr_Topics_CouldNotShowGeneral()];
		[weakSelf loadFirstPage];
	}];
}

- (void)showMuteDurationsForTopic:(int32_t)topicId {
	NSArray *items = @[
		@{@"title" : TGStr_Notification_Mute1h(), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Hours(8), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Days_2(), @"icon" : @"mute"},
		@{@"title" : TGStr_MuteFor_Forever(), @"icon" : @"mute"},
	];
	NSArray *seconds = @[ @(3600), @(8 * 3600), @(2 * 24 * 3600), @(kNotificationMuteForever) ];

	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:self.menuPoint inView:self.navigationController.view onChoice:^(NSInteger choice, NSString *title) {
		TGTopicsViewController *strongSelf = weakSelf;
		if (!strongSelf || choice < 0 || choice >= (NSInteger)seconds.count)
			return;
		strongSelf.actionTopic = nil;
		TGClient *client = [TGClient shared];
		[client setForumTopicInChat:strongSelf.chatId topic:topicId mutedFor:[seconds[choice] integerValue] completion:^(TDError *error) {
			if (error)
				[weakSelf showError:TGStr_Topics_CouldNotMute()];
			[weakSelf loadFirstPage];
		}];
	}];
}

- (void)confirmDeleteTopic:(NSDictionary *)topic {
	self.actionTopic = topic;
	NSString *name = TGTopicString(topic, @"name");
	if (!name.length)
		name = TGStr_Topics_FallbackName();
	NSString *question = TGStr_ChatList_DeleteTopicConfirmationText(name);
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:TGStr_ChatList_DeleteTopicConfirmationAction()
						 message:question
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Delete(), nil];
	alert.tag = kTopicDeleteAlert;
	[alert show];
}

- (void)deleteTopic:(int32_t)topicId {
	if (topicId == 0 || self.deletingTopic)
		return;
	self.deletingTopic = YES;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] deleteForumTopicInChat:self.chatId topic:topicId
								   completion:^(TDError *error) {
									   TGTopicsViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   strongSelf.deletingTopic = NO;
									   if (error)
										   [strongSelf showError:TGStr_Topics_CouldNotDelete()];
									   [strongSelf loadFirstPage];
								   }];
}

@end
