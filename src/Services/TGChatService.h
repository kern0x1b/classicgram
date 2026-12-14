#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDBackground;
@class TDChatPermissions;
@class TDError;
@class TDOk;

@interface TGChatService : NSObject

+ (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *_Nullable title, TDError *_Nullable error))completion;

+ (void)readAllInChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion;

+ (void)secretChatStatusForChat:(int64_t)chatId
					 completion:(void (^ _Nullable)(NSString *_Nullable status, TDError *_Nullable error))completion;

+ (void)canSendInChat:(int64_t)chatId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion;

+ (void)canSendInChat:(int64_t)chatId
				topic:(int64_t)topicId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion;

+ (void)supportChatWithCompletion:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))completion;

+ (void)currentSenderForChatId:(int64_t)chatId completion:(void (^)(int64_t senderId, BOOL isChat, TDError *_Nullable error))completion;

+ (void)setSendAsSenderId:(int64_t)senderId isChat:(BOOL)isChat forChatId:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion;

+ (void)setChatBackground:(TDBackground *)background blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion;

+ (void)setChatBackgroundAtPath:(NSString *)path blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion;

@end

#import "TGChatService+Facade.h"

#import "TGChatService+Facade.h"
