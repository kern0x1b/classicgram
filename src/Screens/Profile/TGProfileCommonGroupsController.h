#import "TGCommonGroupsController.h"

@interface TGProfileCommonGroupsController : TGCommonGroupsController
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, strong) NSArray *chats;
@end
