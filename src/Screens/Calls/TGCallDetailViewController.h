#import "TGCallDetailController.h"

@class TGCallHistoryGroup;

@interface TGCallDetailViewController : TGCallDetailController

- (instancetype)initWithGroup:(TGCallHistoryGroup *)group;
- (void)openProfile;

@end
