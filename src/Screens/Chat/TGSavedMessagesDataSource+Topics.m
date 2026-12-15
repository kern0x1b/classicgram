#import "TGSavedMessagesDataSourceInternal.h"

#import "TGChatViewController.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatState.h"
#import "TGClient+SavedMessages.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGPopupMenu.h"
#import "TGSavedMessagesText.h"
#import "TGSavedMessagesViewController.h"
#import "TGSingleLinePreview.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGSettingsService.h"
#import "TGProfileService.h"
#import "TGMessageService.h"

@implementation TGSavedMessagesDataSource (Topics)

- (BOOL)topicsCanLoadMore {
	return !self.reordering && !self.loading && !self.query.length
		&& (NSInteger)self.topics.count < [TGMessageService savedMessagesTopicCount];
}

- (void)reloadTopics {
	if (self.loading)
		return;
	self.loading = YES;
	if (!self.loadedOnce)
		[self redraw];

	__weak typeof(self) weakSelf = self;
	[TGMessageService loadSavedMessagesTopicsWithLimit:kSavedTopicPage
											 completion:^(NSArray<TDSavedMessagesTopic *> *topics) {
												 TGSavedMessagesDataSource *strongSelf = weakSelf;
												 if (!strongSelf)
													 return;
												 strongSelf.loading = NO;
												 strongSelf.loadedOnce = YES;
												 [strongSelf applyTopics:topics];
											 }];
}

- (void)applyCachedTopics {
	[self applyTopics:[TGMessageService cachedSavedMessagesTopics]];
}

- (void)applyTopics:(NSArray *)topics {
	if (self.reordering)
		return;

	NSMutableArray *clean = [NSMutableArray array];
	if ([topics isKindOfClass:NSArray.class]) {
		for (id topic in topics) {
			if ([topic isKindOfClass:TDSavedMessagesTopic.class])
				[clean addObject:topic];
		}
	}

	NSMutableArray *ordered = [NSMutableArray arrayWithCapacity:clean.count];
	for (TDSavedMessagesTopic *topic in clean) {
		if (topic.isPinned)
			[ordered addObject:topic];
	}
	for (TDSavedMessagesTopic *topic in clean) {
		if (!topic.isPinned)
			[ordered addObject:topic];
	}

	self.topics = ordered;
	if (self.query.length)
		self.topicHits = [self topicsMatchingQuery:self.query];
	[self fetchMissingAvatars];
	[self redraw];
}

- (void)downloadTopicAvatarFileId:(NSNumber *)fileId {
	if (!fileId || [fileId longLongValue] <= 0 ||
		self.avatars[fileId] || [self.avatarsRequested containsObject:fileId])
		return;
	[self.avatarsRequested addObject:fileId];

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[fileId longLongValue] completion:^(NSString *path) {
		if (!path.length)
			return;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *image = nil;
			@autoreleasepool {
				image = TGDecodeSquareThumbnail(path, kSavedAvatar);
			}
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				TGSavedMessagesDataSource *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				strongSelf.avatars[fileId] = image;
				[strongSelf redraw];
			});
		});
	}];
}

- (void)fetchMissingAvatars {
	__weak typeof(self) weakSelf = self;
	for (TDSavedMessagesTopic *topic in self.topics) {
		NSString *kind = TGSavedTopicKind(topic);
		if ([kind isEqualToString:@"myNotes"] || [kind isEqualToString:@"authorHidden"])
			continue;
		int64_t chatId = TGSavedOriginChatId(topic);
		if (!chatId)
			continue;

		NSNumber *chatKey = @(chatId);
		NSNumber *fileId = self.chatFileIds[chatKey] ?: [TGProfileService photoFileIdForChat:chatId];
		if (fileId && fileId.longLongValue > 0) {
			self.chatFileIds[chatKey] = fileId;
			[self downloadTopicAvatarFileId:fileId];
			continue;
		}

		if ([self.avatarChatIdsRequested containsObject:chatKey])
			continue;
		[self.avatarChatIdsRequested addObject:chatKey];

		[TGSettingsService resolvePhotoFileIdForChatId:chatId completion:^(NSNumber *fetchedFileId) {
			TGSavedMessagesDataSource *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (fetchedFileId && fetchedFileId.integerValue > 0)
				strongSelf.chatFileIds[chatKey] = fetchedFileId;
			[strongSelf downloadTopicAvatarFileId:fetchedFileId];
		}];
	}
}

- (UIImage *)avatarForTopic:(TDSavedMessagesTopic *)topic {
	NSString *kind = TGSavedTopicKind(topic);
	if ([kind isEqualToString:@"myNotes"] || [kind isEqualToString:@"authorHidden"])
		return [self specialImageForKey:kind];

	int64_t chatId = TGSavedOriginChatId(topic);
	if (!chatId)
		return nil;
	NSNumber *fileId = self.chatFileIds[@(chatId)] ?: [TGProfileService photoFileIdForChat:chatId];
	return fileId ? self.avatars[fileId] : nil;
}

- (NSString *)previewForTopic:(TDSavedMessagesTopic *)topic {
	NSString *draft = [TGMessageService draftTextForSavedMessagesTopic:topic];
	NSString *text = [TGMessageService previewForSavedMessagesTopic:topic];
	if (draft.length)
		return TGSingleLinePreviewText([NSString stringWithFormat:@"%@ %@", TGStr_DialogList_Draft(), draft]);
	if (text.length)
		return TGSingleLinePreviewText(topic.lastMessage.isOutgoing
				? [NSString stringWithFormat:@"%@: %@", TGStr_DialogList_You(), text]
				: text);
	return nil;
}

- (NSArray *)topicsMatchingQuery:(NSString *)query {
	NSMutableArray *hits = [NSMutableArray array];
	for (TDSavedMessagesTopic *topic in self.topics) {
		NSString *title = TGSavedTopicTitle(topic);
		if ([title rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound)
			[hits addObject:topic];
	}
	return hits;
}

- (NSInteger)pinnedCount {
	NSInteger count = 0;
	for (TDSavedMessagesTopic *topic in self.topics) {
		if (topic.isPinned)
			count++;
		else
			break;
	}
	return count;
}

- (void)beginReordering {
	if ([self pinnedCount] < 2)
		return;

	self.reordering = YES;
	self.orderDirty = NO;
	[self.controller setEditing:YES animated:YES];
	[self redraw];
}

- (void)finishReordering {
	self.reordering = NO;
	[self.controller setEditing:NO animated:YES];

	if (!self.orderDirty) {
		[self applyCachedTopics];
		return;
	}
	self.orderDirty = NO;

	NSMutableArray *ids = [NSMutableArray array];
	for (TDSavedMessagesTopic *topic in self.topics) {
		if (!topic.isPinned)
			break;
		if (topic.identifier)
			[ids addObject:@(topic.identifier)];
	}
	if (ids.count < 2) {
		[self applyCachedTopics];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGMessageService setPinnedSavedMessagesTopics:ids completion:^(BOOL ok) {
		TGSavedMessagesDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok)
			[strongSelf showError:TGStr_Topics_CouldNotReorder()];
		[strongSelf applyCachedTopics];
	}];
}

- (void)moveTopicFrom:(NSInteger)from to:(NSInteger)to {
	NSInteger pinned = [self pinnedCount];
	if (from >= pinned || from >= (NSInteger)self.topics.count)
		return;

	NSMutableArray *ordered = [self.topics mutableCopy];
	TDSavedMessagesTopic *topic = ordered[from];
	[ordered removeObjectAtIndex:from];
	NSInteger target = MIN(MAX(to, 0), pinned - 1);
	[ordered insertObject:topic atIndex:target];
	self.topics = ordered;
	self.orderDirty = YES;
}

- (void)showTopicMenuForTopic:(TDSavedMessagesTopic *)topic identifier:(NSString *)identifier {
	if (self.reordering)
		return;
	self.actionTopic = topic;

	BOOL pinned = topic.isPinned;

	NSMutableArray *items = [NSMutableArray array];
	NSMutableArray *keys = [NSMutableArray array];

	[items addObject:@{@"title" : (pinned ? TGStr_ChatList_Context_Unpin() : TGStr_ChatList_Context_Pin()),
		@"icon" : (pinned ? @"unpin" : @"pin")}];
	[keys addObject:@"pin"];

	if (pinned && [self pinnedCount] > 1) {
		[items addObject:@{@"title" : TGStr_Chat_InlineTopicMenu_Reorder(), @"icon" : @"pin"}];
		[keys addObject:@"reorder"];
	}

	[items addObject:@{@"title" : TGStr_Chat_ClearByDate(), @"icon" : @"delete"}];
	[keys addObject:@"range"];

	[items addObject:@{@"title" : TGStr_Common_Delete(),
		@"icon" : @"delete",
		@"destructive" : @YES}];
	[keys addObject:@"delete"];

	UIView *host = self.controller.navigationController.view;
	CGRect rect = [self.controller rectForRowWithIdentifier:identifier];
	CGPoint where = [self.controller.tableView convertPoint:
			CGPointMake(120, CGRectGetMaxY(rect) - 10)
											  toView:host];

	self.actionTopicPoint = where;
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:host
				  onChoice:^(NSInteger choice, NSString *title) {
					  if (choice < 0 || choice >= (NSInteger)keys.count)
						  return;
					  [weakSelf runTopicAction:keys[choice] fromRect:rect];
				  }];
}

- (void)runTopicAction:(NSString *)key fromRect:(CGRect)rect {
	TDSavedMessagesTopic *topic = self.actionTopic;
	if (!topic)
		return;

	int64_t topicId = topic.identifier;
	__weak typeof(self) weakSelf = self;

	if ([key isEqualToString:@"pin"]) {
		BOOL pin = !topic.isPinned;
		self.actionTopic = nil;
		[TGMessageService setSavedMessagesTopic:topicId pinned:pin completion:^(BOOL ok) {
			TGSavedMessagesDataSource *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!ok)
				[strongSelf showError:pin ? TGStr_Topics_CouldNotPin() : TGStr_Topics_CouldNotUnpin()];
			[strongSelf applyCachedTopics];
		}];
		return;
	}

	if ([key isEqualToString:@"reorder"]) {
		self.actionTopic = nil;
		[self beginReordering];
		return;
	}

	if ([key isEqualToString:@"range"]) {
		self.actionTopic = nil;
		self.rangeTopicId = topicId;
		[self showRangeDayPicker];
		return;
	}

	if ([key isEqualToString:@"delete"]) {
		NSString *message = TGStr_ChatList_DeleteSavedPeerConfirmation(TGSavedTopicTitle(topic));
		self.actionTopic = nil;
		__weak typeof(self) weakSelf = self;
		[TGActionSheet confirmDestructiveWithTitle:message
								  destructiveTitle:TGStr_Common_Delete()
										  fromRect:rect
										inView:self.controller.tableView
										completion:^{
											if (!topicId)
												return;
											[TGMessageService deleteSavedMessagesTopic:topicId completion:^(BOOL ok) {
												TGSavedMessagesDataSource *strongSelf = weakSelf;
												if (!strongSelf)
													return;
												if (!ok)
													[strongSelf showError:TGStr_Topics_CouldNotDelete()];
												[strongSelf applyCachedTopics];
											}];
										}
										 cancelled:nil];
	}
}

- (void)openTopic:(TDSavedMessagesTopic *)topic {
	if (self.reordering)
		return;

	int64_t topicId = topic.identifier;
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!topicId || !chatId)
		return;

	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.savedTopicId = topicId;
	vc.savedTopicOriginChatId = TGSavedOriginChatId(topic);
	vc.chatTitle = TGSavedTopicTitle(topic);
	[self presentSavedChat:vc];
}

@end
