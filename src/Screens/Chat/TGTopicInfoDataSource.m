#import "TGTopicInfoDataSource.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTopicMuteText.h"
#import "TGTopicsViewControllerInternal.h"

@implementation TGTopicInfoDataSource

- (void)addDetailTo:(NSMutableArray *)rows title:(NSString *)title value:(NSString *)value {
	NSString *identifier = [NSString stringWithFormat:@"detail.%lu", (unsigned long)rows.count];
	[rows addObject:[TGTableRow valueRowWithIdentifier:identifier title:title detail:value copyable:NO]];
}

- (NSArray *)detailRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSString *name = self.topicName.length ? self.topicName : TGStr_Topics_Info_DefaultTopicName();
	[self addDetailTo:rows title:TGStr_Checkout_Name() value:name];

	NSDictionary *t = self.topic;
	if (!t)
		return rows;
	[self addDetailTo:rows title:TGStr_SecretChat_Status()
		value:TGTopicFlag(t, @"isClosed") ? TGStr_Topics_Info_Closed() : TGStr_Topics_Info_Open()];
	if (TGTopicFlag(t, @"isGeneral"))
		[self addDetailTo:rows title:TGStr_Topics_Info_GeneralLabel()
			value:TGTopicFlag(t, @"isHidden") ? TGStr_Topics_Hidden() : TGStr_Topics_Info_Shown()];
	[self addDetailTo:rows title:TGStr_Topics_Info_PinnedLabel()
		value:TGTopicFlag(t, @"isPinned") ? TGStr_Common_Yes() : TGStr_Common_No()];
	[self addDetailTo:rows title:TGStr_Notifications_Title() value:TGTopicMuteText(TGTopicInteger(t, @"muteFor"))];
	[self addDetailTo:rows title:TGStr_DialogList_Unread()
		value:[NSString stringWithFormat:@"%ld", (long)TGTopicInteger(t, @"unread")]];
	NSInteger mentions = TGTopicInteger(t, @"unreadMentions");
	NSInteger reactions = TGTopicInteger(t, @"unreadReactions");
	if (mentions > 0)
		[self addDetailTo:rows title:TGStr_Settings_Mentions() value:[NSString stringWithFormat:@"%ld", (long)mentions]];
	if (reactions > 0)
		[self addDetailTo:rows title:TGStr_PeerInfo_AllowedReactions_Title()
			value:[NSString stringWithFormat:@"%ld", (long)reactions]];
	double date = TGTopicDouble(t, @"date");
	if (date > 0)
		[self addDetailTo:rows title:TGStr_Topics_Info_LastMessageLabel() value:TGTopicDate(date)];
	return rows;
}

- (NSArray *)recentRows {
	if (!self.recent.count) {
		TGTableRow *empty = [TGTableRow subtitleRowWithIdentifier:@"recent.empty"
			title:TGStr_Conversation_EmptyPlaceholder() subtitle:nil action:nil];
		empty.tone = TGTableRowToneMuted;
		[empty styledWithTitleStyle:TGTableTextStyleRegular15 detailStyle:TGTableTextStyleRegular12 detailLines:1 disclosed:NO];
		return @[ empty ];
	}
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger index = 0; index < self.recent.count; index++) {
		NSDictionary *message = self.recent[self.recent.count - 1 - index];
		NSString *text = TGTopicString(message, @"text");
		NSString *when = TGTopicDate(TGTopicDouble(message, @"date"));
		NSString *detail = TGTopicFlag(message, @"outgoing") ? TGStr_Topics_Info_YouAtDateFormat(when) : when;
		NSString *identifier = [NSString stringWithFormat:@"recent.%lu", (unsigned long)index];
		[rows addObject:[[TGTableRow subtitleRowWithIdentifier:identifier
			title:text.length ? text : TGStr_Message_File() subtitle:detail action:nil] styledWithTitleStyle:TGTableTextStyleRegular15 detailStyle:TGTableTextStyleRegular12 detailLines:1 disclosed:NO]];
	}
	return rows;
}

- (void)unpinAll {
	self.onUnpinAll();
}

@end
