#import "TGSearchCalendarController.h"

@class TDSearchMessagesFilter;

@interface TGSearchCalendarViewController : TGSearchCalendarController
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, strong) TDSearchMessagesFilter *calendarFilter;
@property (nonatomic, strong) TDSearchMessagesFilter *positionsFilter;
@property (nonatomic, copy) void (^onPickDate)(NSInteger date);
@end
