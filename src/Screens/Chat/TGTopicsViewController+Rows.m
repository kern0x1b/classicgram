#import "TGTopicsViewControllerInternal.h"
#import "TGStrings.h"
#import "TGClient+Forums.h"
#import "TGCustomEmojiCache.h"

@implementation TGTopicsViewController (Rows)

- (void)rebuildTopicRows {
	NSMutableArray *pinned = [NSMutableArray array];
	NSMutableArray *rest = [NSMutableArray array];
	if (self.searchResults) {
		for (NSDictionary *topic in self.searchResults)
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

- (TGTableRow *)rowForTopic:(NSDictionary *)topic {
	int32_t topicId = [self topicIdOf:topic];
	TGTopicRowData *data = [TGTopicRowData dataForTopic:topic topicId:topicId
												 avatar:[self avatarForTopic:topic topicId:topicId]];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"topic.%d", topicId]
													  height:kTopicRowHeight
														data:data];
	__weak typeof(self) weakSelf = self;
	if (TGTopicLongLong(topic, @"threadId") != 0)
		row.action = ^{
			[weakSelf openTopic:topic];
		};
	row.longPressAction = ^{
		[weakSelf showMenuForTopic:topic topicId:topicId];
	};
	if (!self.reordering && !TGTopicFlag(topic, @"isGeneral") && [self canDeleteTopic:topic]) {
		row.removeTitle = TGStr_Common_Delete();
		row.removeAction = ^{
			[weakSelf confirmDeleteTopic:topic];
		};
	}
	return row;
}

- (UIImage *)avatarForTopic:(NSDictionary *)topic topicId:(int32_t)topicId {
	BOOL isGeneral = TGTopicFlag(topic, @"isGeneral");
	NSString *name = TGTopicString(topic, @"name");
	NSString *title = name.length ? name : TGStr_Topics_DefaultName();
	NSString *initials = TGTopicInitial(title);
	NSInteger rgb = TGTopicInteger(topic, @"iconColor");

	UIImage *avatar;
	if (isGeneral)
		avatar = [TGIcons generalTopicAvatarOfSide:kTopicAvatar];
	else if (rgb > 0)
		avatar = TGTopicAvatarImage(initials, kTopicAvatar, rgb);
	else
		avatar = [TGIcons avatarWithInitials:initials size:kTopicAvatar colourId:topicId];

	long long iconEmojiId = isGeneral ? 0 : TGTopicLongLong(topic, @"iconEmojiId");
	if (iconEmojiId) {
		UIImage *customEmojiImage = TGCustomEmojiCachedImage(iconEmojiId);
		if (customEmojiImage)
			avatar = customEmojiImage;
		else
			TGCustomEmojiRequestImage(iconEmojiId);
	}
	return avatar;
}

- (void)openTopic:(NSDictionary *)topic {
	if (self.reordering)
		return;
	[self.view endEditing:YES];

	long long threadId = TGTopicLongLong(topic, @"threadId");
	if (threadId == 0)
		return;

	NSString *name = TGTopicString(topic, @"name");
	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = self.chatId;
	vc.threadId = threadId;
	vc.chatTitle = name.length ? name : TGStr_Topics_DefaultName();
	vc.group = YES;
	[self.navigationController pushViewController:vc animated:YES];

	int32_t topicId = [self topicIdOf:topic];
	if (topicId != 0 && TGTopicInteger(topic, @"unread") > 0)
		[[TGClient shared] markForumTopicReadInChat:self.chatId topic:topicId completion:nil];
}

@end
