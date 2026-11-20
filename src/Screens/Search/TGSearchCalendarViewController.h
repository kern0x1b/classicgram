#import "TGSearchCalendarController.h"

@interface TGSearchCalendarViewController : TGSearchCalendarController
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, copy) NSString *calendarFilterName;
@property (nonatomic, copy) NSString *positionsFilterName;
@property (nonatomic, copy) void (^onPickDate)(NSInteger date);
@end
