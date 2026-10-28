#import "TGCallHistoryItem.h"

@implementation TGCallHistoryItem

- (instancetype)initWithMessageId:(int64_t)messageId
						   chatId:(int64_t)chatId
						   userId:(int64_t)userId
							 name:(NSString *)name
							 date:(int32_t)date
						 outgoing:(BOOL)outgoing
							video:(BOOL)video
						   missed:(BOOL)missed
						 declined:(BOOL)declined
						 duration:(NSInteger)duration {
	self = [super init];
	if (self) {
		_messageId = messageId;
		_chatId = chatId;
		_userId = userId;
		_name = name;
		_date = date;
		_outgoing = outgoing;
		_video = video;
		_missed = missed;
		_declined = declined;
		_duration = duration;
		_wasMissedByMe = missed && !declined && !outgoing;
	}
	return self;
}

@end
