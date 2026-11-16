#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDError;

@interface TGChatService : NSObject

+ (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *_Nullable title, TDError *_Nullable error))completion;

+ (void)readAllInChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion;

+ (void)supportChatWithCompletion:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))completion;

+ (void)currentSenderForChatId:(int64_t)chatId completion:(void (^)(int64_t senderId, BOOL isChat, TDError *_Nullable error))completion;

+ (void)setSendAsSenderId:(int64_t)senderId isChat:(BOOL)isChat forChatId:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGChatService+Facade.h"

#import "TGChatService+Facade.h"
