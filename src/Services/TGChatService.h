#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDBackground;
@class TDError;
@class TDOk;

@interface TGChatService : NSObject

+ (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *_Nullable title, TDError *_Nullable error))completion;

+ (void)readAllInChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion;

+ (void)setChatBackground:(TDBackground *)background blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion;

+ (void)setChatBackgroundAtPath:(NSString *)path blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion;

@end

#import "TGChatService+Facade.h"
