#import <Foundation/Foundation.h>

@class TDChat;
@class TDError;
@class TDSecretChat;

@interface TGSecretChatService : NSObject

+ (void)createSecretChatWithUser:(int64_t)userId completion:(void (^)(TDChat *_Nullable chat, TDSecretChat *_Nullable secret, TDError *_Nullable error))completion;

+ (void)secretChatForChatId:(int64_t)chatId completion:(void (^)(TDSecretChat *_Nullable secret, TDError *_Nullable error))completion;

@end

#import "TGSecretChatService+Facade.h"
