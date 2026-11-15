#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDError;

@interface TGChatService : NSObject

+ (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *_Nullable title, TDError *_Nullable error))completion;

+ (void)readAllInChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion;

+ (void)supportChatWithCompletion:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))completion;

@end

#import "TGChatService+Facade.h"
