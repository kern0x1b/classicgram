#import <Foundation/Foundation.h>

@class TDOk;
@class TDChatInviteLink;
@class TDChatMember;
@class TDChatPermissions;
@class TDError;

@interface TGGroupService : NSObject

+ (void)setUsername:(NSString *)username forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)setUsername:(NSString *)username active:(BOOL)active forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)reorderUsernames:(NSArray<NSString *> *)usernames forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;

+ (void)defaultPermissionsInGroup:(int64_t)chatId completion:(void (^)(TDChatPermissions *_Nullable permissions, TDError *_Nullable error))completion;
+ (void)primaryInviteLinkForGroup:(int64_t)chatId completion:(void (^)(TDChatInviteLink *_Nullable link, TDError *_Nullable error))completion;

+ (void)memberOfUser:(int64_t)userId inGroup:(int64_t)chatId completion:(void (^)(TDChatMember *_Nullable member, TDError *_Nullable error))completion;
+ (void)myMemberInGroup:(int64_t)chatId completion:(void (^)(TDChatMember *_Nullable member, TDError *_Nullable error))completion;
+ (void)permissionsOfUser:(int64_t)userId inGroup:(int64_t)chatId completion:(void (^)(TDChatPermissions *_Nullable permissions, BOOL isRestricted, NSInteger untilDate, TDError *_Nullable error))completion;

@end

#import "TGGroupService+Facade.h"
