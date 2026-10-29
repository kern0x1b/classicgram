#import "TGSupergroupUsernamesScreenController.h"

@interface TGSupergroupUsernamesViewController : TGSupergroupUsernamesScreenController
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSMutableArray *active;
@property (nonatomic, strong) NSMutableArray *disabled;
@property (nonatomic, copy) NSString *editableUsername;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, copy) void (^onChanged)(NSArray *active, NSArray *disabled);
- (id)initWithChatId:(int64_t)chatId
	  activeUsernames:(NSArray *)active
	disabledUsernames:(NSArray *)disabled
	 editableUsername:(NSString *)editableUsername;
@end
