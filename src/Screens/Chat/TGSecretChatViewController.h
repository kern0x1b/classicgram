#import <UIKit/UIKit.h>
#import "TGSecretChatController.h"

@interface TGSecretChatViewController : TGSecretChatController <UIActionSheetDelegate>
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) int64_t userId;
@property (nonatomic, copy) NSString *peerName;
@property (nonatomic, assign) int secretChatId;
@property (nonatomic, copy) NSString *stateText;
@property (nonatomic, copy) NSString *sendText;
@property (nonatomic, assign) NSInteger ttl;
@property (nonatomic, strong) NSArray *ladder;
@end
