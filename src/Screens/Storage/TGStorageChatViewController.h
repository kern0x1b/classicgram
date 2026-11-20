#import "TGStorageChatController.h"

@interface TGStorageChatViewController : TGStorageChatController

- (instancetype)initWithChatId:(int64_t)chatId chatTitle:(NSString *)chatTitle bytes:(long long)bytes didChange:(void (^)(void))didChange;

@end
