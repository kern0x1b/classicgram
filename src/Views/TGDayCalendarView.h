#import <UIKit/UIKit.h>

@interface TGDayCalendarView : UIView

+ (void)showForChat:(int64_t)chatId
	   savedTopicId:(int64_t)savedTopicId
directMessagesTopicId:(int64_t)directMessagesTopicId
		 aroundDate:(NSTimeInterval)date
		loadedDates:(NSArray *)loadedMessageDates
	 reachesPresent:(BOOL)reachesPresent
			 inView:(UIView *)host
		  asPopover:(BOOL)asPopover
		 anchorRect:(CGRect)anchorRect
		  onPickDay:(void (^)(NSTimeInterval seekDate, NSTimeInterval dayStart))pick;

+ (void)dismiss;

@end
