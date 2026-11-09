#import <Foundation/Foundation.h>

@class TDOk;
@class TDError;

@interface TGGroupService : NSObject

+ (void)supergroupIdForChatId:(int64_t)chatId completion:(void (^)(int64_t supergroupId, TDError *_Nullable error))completion;
+ (void)setUsername:(NSString *)username forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)setUsername:(NSString *)username active:(BOOL)active forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)reorderUsernames:(NSArray<NSString *> *)usernames forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;

@end

#import "TGGroupService+Facade.h"
