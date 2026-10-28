#import <Foundation/Foundation.h>

@class TDError;
@class TDMessageCalendar;

@interface TGMessageCalendarService : NSObject

+ (void)messageCalendarForChat:(int64_t)chatId
						filter:(NSString *)filter
				 fromMessageId:(int64_t)fromMessageId
					completion:(void (^)(TDMessageCalendar *calendar, TDError *error))completion;

@end
