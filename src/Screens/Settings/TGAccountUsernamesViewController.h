#import "TGAccountUsernamesScreenController.h"

@interface TGAccountUsernamesViewController : TGAccountUsernamesScreenController
@property (nonatomic, strong) NSMutableArray *active;
@property (nonatomic, strong) NSMutableArray *disabled;
@property (nonatomic, copy) NSString *editableUsername;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, copy) void (^onChanged)(NSArray *active, NSArray *disabled);
- (id)initWithActiveUsernames:(NSArray *)active
			disabledUsernames:(NSArray *)disabled
			 editableUsername:(NSString *)editableUsername;
@end
