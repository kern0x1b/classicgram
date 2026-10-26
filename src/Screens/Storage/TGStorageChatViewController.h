#import "TGTableScreenController.h"

@interface TGStorageChatViewController : TGTableScreenController

- (instancetype)initWithChatId:(int64_t)chatId chatTitle:(NSString *)chatTitle bytes:(long long)bytes didChange:(void (^)(void))didChange;

@end
