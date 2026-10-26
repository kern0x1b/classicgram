#import "TGTableScreenController.h"

@interface TGSimilarBotsViewController : TGTableScreenController
@property (nonatomic, assign) int64_t botUserId;
@property (nonatomic, copy) void (^onPick)(NSDictionary *entry);
@end
