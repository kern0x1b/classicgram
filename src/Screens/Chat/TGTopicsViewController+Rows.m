#import "TGTopicsViewControllerInternal.h"
#import "TGTopicRowModel.h"
#import "TDLib.h"
#import "TGStrings.h"
#import "TGForumTopicService.h"
#import "TGCustomEmojiCache.h"

@implementation TGTopicsViewController (Rows)

- (void)rebuildTopicModels {
	NSMutableArray *pinned = [NSMutableArray array];
	NSMutableArray *rest = [NSMutableArray array];
	if (self.searchResults) {
		for (TDForumTopic *topic in self.searchResults) {
			BOOL canDelete = !self.reordering && !topic.info.isGeneral && [self canDeleteTopic:topic];
			[rest addObject:[TGTopicRowModel modelWithTopic:topic avatar:[self avatarForTopic:topic] canDelete:canDelete]];
		}
	} else {
		NSInteger pinnedCount = [self pinnedCount];
		for (NSInteger index = 0; index < (NSInteger)self.topics.count; index++) {
			TDForumTopic *topic = self.topics[index];
			BOOL canDelete = !self.reordering && !topic.info.isGeneral && [self canDeleteTopic:topic];
			TGTopicRowModel *model = [TGTopicRowModel modelWithTopic:topic avatar:[self avatarForTopic:topic] canDelete:canDelete];
			if (index < pinnedCount)
				[pinned addObject:model];
			else
				[rest addObject:model];
		}
	}
	self.pinnedRowList = pinned;
	self.topicRowList = rest;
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
