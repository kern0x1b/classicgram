#import "TGMessageCalendarService.h"
#import "TGClient+Search.h"

@implementation TGMessageCalendarService

+ (void)messageCalendarForChat:(int64_t)chatId
						 topic:(TDMessageTopic *)topic
						filter:(NSString *)filter
				 fromMessageId:(int64_t)fromMessageId
					completion:(void (^)(TDMessageCalendar *calendar, TDError *error))completion {
	[[TGClient shared] messageCalendarForChat:chatId
										topic:topic
									   filter:filter
								fromMessageId:fromMessageId
								   completion:completion];
}

@end
