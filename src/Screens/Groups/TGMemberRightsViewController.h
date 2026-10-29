#import "TGMemberRightsScreenController.h"

@interface TGMemberRightsViewController : TGMemberRightsScreenController

@property (nonatomic, assign) BOOL canTransferOwnership;
@property (nonatomic, assign) BOOL basicGroupAdmin;
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, copy) void (^onTransferOwnership)(void);

- (id)initWithChatId:(int64_t)chatId userId:(int64_t)userId
				name:(NSString *)name
		 restricting:(BOOL)restricting;
- (id)initWithDefaultPermissionsOfChat:(int64_t)chatId;
- (id)initForBanningWithChatId:(int64_t)chatId userId:(int64_t)userId name:(NSString *)name;

@end
