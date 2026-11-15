#import "TGTopicsViewControllerInternal.h"
#import "TDLib.h"
#import "TGStrings.h"
#import "TGForumTopicService.h"
#import "TGCustomEmojiCache.h"

@implementation TGTopicsViewController (Rows)

- (void)rebuildTopicRows {
	NSMutableArray *pinned = [NSMutableArray array];
	NSMutableArray *rest = [NSMutableArray array];
	if (self.searchResults) {
		for (TDForumTopic *topic in self.searchResults)
			[rest addObject:[self rowForTopic:topic]];
	} else {
		NSInteger pinnedCount = [self pinnedCount];
		for (NSInteger index = 0; index < (NSInteger)self.topics.count; index++) {
			TGTableRow *row = [self rowForTopic:self.topics[index]];
			if (index < pinnedCount)
				[pinned addObject:row];
			else
				[rest addObject:row];
		}
	}
	self.pinnedRowList = pinned;
	self.topicRowList = rest;
}

- (TGTableRow *)rowForTopic:(TDForumTopic *)topic {
	int32_t topicId = [self topicIdOf:topic];
	TGTopicRowData *data = [TGTopicRowData dataForTopic:topic avatar:[self avatarForTopic:topic]];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"topic.%d", topicId]
													  height:kTopicRowHeight
														data:data];
	__weak typeof(self) weakSelf = self;
	if (topic.info.forumTopicId != 0)
		row.action = ^{
			[weakSelf openTopic:topic];
		};
	row.longPressAction = ^{
		[weakSelf showMenuForTopic:topic topicId:topicId];
	};
	if (!self.reordering && !topic.info.isGeneral && [self canDeleteTopic:topic]) {
		row.removeTitle = TGStr_Common_Delete();
		row.removeAction = ^{
			[weakSelf confirmDeleteTopic:topic];
		};
	}
	return row;
}

- (UIImage *)avatarForTopic:(TDForumTopic *)topic {
	TDForumTopicInfo *info = topic.info;
	BOOL isGeneral = info.isGeneral;
	NSString *name = info.name;
	NSString *title = name.length ? name : TGStr_Topics_DefaultName();
	NSString *initials = TGTopicInitial(title);
	NSInteger rgb = info.icon.color;

	UIImage *avatar;
	if (isGeneral)
		avatar = [TGIcons generalTopicAvatarOfSide:kTopicAvatar];
	else if (rgb > 0)
		avatar = TGTopicAvatarImage(initials, kTopicAvatar, rgb);
	else
		avatar = [TGIcons avatarWithInitials:initials size:kTopicAvatar colourId:info.forumTopicId];

	long long iconEmojiId = isGeneral ? 0 : info.icon.customEmojiId;
	if (iconEmojiId) {
		UIImage *customEmojiImage = TGCustomEmojiCachedImage(iconEmojiId);
		if (customEmojiImage)
			avatar = customEmojiImage;
		else
			TGCustomEmojiRequestImage(iconEmojiId);
	}
	return avatar;
}

- (void)openTopic:(TDForumTopic *)topic {
	if (self.reordering)
		return;
	[self.view endEditing:YES];

	int32_t threadId = topic.info.forumTopicId;
	if (threadId == 0)
		return;

	NSString *name = topic.info.name;
	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = self.chatId;
	vc.threadId = threadId;
	vc.chatTitle = name.length ? name : TGStr_Topics_DefaultName();
	vc.group = YES;
	[self.navigationController pushViewController:vc animated:YES];

	int32_t topicId = [self topicIdOf:topic];
	if (topicId != 0 && topic.unreadCount > 0)
		[TGForumTopicService markForumTopicReadWithChatId:self.chatId forumTopicId:topicId completion:nil];
}

@end
