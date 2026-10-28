#import "TGTopicRowData.h"

#import "TDLib.h"
#import "TGForumsDerivation.h"
#import "TGTopicCell.h"
#import "TGTopicsHelpers.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGTopicRowData

+ (instancetype)dataForTopic:(TDForumTopic *)topic avatar:(UIImage *)avatar {
	TGTopicRowData *data = [[self alloc] init];
	TDForumTopicInfo *info = topic.info;
	NSInteger unread = topic.unreadCount;
	NSInteger mentions = topic.unreadMentionCount;
	NSInteger reactions = topic.unreadReactionCount;
	NSString *name = info.name;
	NSString *text = TGForumsMessagePreview(topic.lastMessage);
	BOOL closed = info.isClosed;
	BOOL hidden = info.isHidden;
	BOOL isGeneral = info.isGeneral;

	data->_topicId = info.forumTopicId;
	data->_title = name.length ? name : TGStr_Topics_DefaultName();
	if (isGeneral && hidden) {
		data->_preview = text.length ? TGStr_PeerInfo_HiddenCommunityStatus(text) : TGStr_Topics_Hidden();
	} else if (closed) {
		data->_preview = text.length ? TGStr_Notification_ForumTopicClosedStatus(text) : TGStr_Notification_ForumTopicClosed();
		data->_previewIsClosed = YES;
	} else if (hidden) {
		data->_preview = text.length ? TGStr_PeerInfo_HiddenCommunityStatus(text) : TGStr_Topics_Hidden();
	} else {
		data->_preview = text;
	}
	data->_date = TGTopicDate(topic.lastMessage.date);

	if (unread > 0)
		data->_badgeText = unread < 1000
			? [NSString stringWithFormat:@"%ld", (long)unread]
			: [NSString stringWithFormat:@"%ldK", (long)(unread / 1000)];
	else if (mentions > 0)
		data->_badgeText = @"@";
	else if (reactions > 0)
		data->_badgeText = @"♥";

	data->_pinned = topic.isPinned && unread <= 0 && mentions <= 0 && reactions <= 0;
	data->_muted = topic.notificationSettings.muteFor > 0;
	data->_avatar = avatar;
	return data;
}

- (Class)slotCellClass {
	return [TGTopicCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTopicRowData class]])
		return NO;
	TGTopicRowData *other = (TGTopicRowData *)data;
	return self.topicId == other.topicId
		&& [self.title isEqualToString:other.title]
		&& [self.preview isEqualToString:other.preview]
		&& self.previewIsClosed == other.previewIsClosed
		&& [self.date isEqualToString:other.date]
		&& (self.badgeText == other.badgeText || [self.badgeText isEqualToString:other.badgeText])
		&& self.pinned == other.pinned
		&& self.muted == other.muted
		&& self.avatar == other.avatar;
}

@end
