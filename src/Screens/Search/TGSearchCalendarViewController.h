#import "TGSearchCalendarScreenController.h"

@interface TGSearchCalendarViewController : TGSearchCalendarScreenController
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, copy) NSString *calendarFilterName;
@property (nonatomic, copy) NSString *positionsFilterName;
@property (nonatomic, copy) void (^onPickDate)(NSInteger date);
@end
