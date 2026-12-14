#import <Foundation/Foundation.h>

@class TDBasicGroup;
@class TDBasicGroupFullInfo;
@class TDChat;
@class TDOk;
@class TDChatInviteLink;
@class TDChatMember;
@class TDChatPermissions;
@class TDError;
@class TDSupergroup;
@class TDSupergroupFullInfo;

@interface TGGroupService : NSObject

+ (void)supergroupIdForChatId:(int64_t)chatId completion:(void (^)(int64_t supergroupId, TDError *_Nullable error))completion;
+ (void)setUsername:(NSString *)username forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)setUsername:(NSString *)username active:(BOOL)active forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;
+ (void)reorderUsernames:(NSArray<NSString *> *)usernames forChatId:(int64_t)chatId completion:(void (^)(TDOk *_Nullable result, TDError *_Nullable error))completion;

+ (void)groupInfoForChatId:(int64_t)chatId completion:(void (^)(TDChat *_Nullable chat, TDBasicGroup *_Nullable basicGroup, TDBasicGroupFullInfo *_Nullable basicGroupFullInfo, TDSupergroup *_Nullable supergroup, TDSupergroupFullInfo *_Nullable supergroupFullInfo, TDError *_Nullable error))completion;

+ (void)defaultPermissionsInGroup:(int64_t)chatId completion:(void (^)(TDChatPermissions *_Nullable permissions, TDError *_Nullable error))completion;
+ (void)primaryInviteLinkForGroup:(int64_t)chatId completion:(void (^)(TDChatInviteLink *_Nullable link, TDError *_Nullable error))completion;

+ (void)memberOfUser:(int64_t)userId inGroup:(int64_t)chatId completion:(void (^)(TDChatMember *_Nullable member, TDError *_Nullable error))completion;
+ (void)myMemberInGroup:(int64_t)chatId completion:(void (^)(TDChatMember *_Nullable member, TDError *_Nullable error))completion;
+ (void)permissionsOfUser:(int64_t)userId inGroup:(int64_t)chatId completion:(void (^)(TDChatPermissions *_Nullable permissions, BOOL isRestricted, NSInteger untilDate, TDError *_Nullable error))completion;

+ (void)dismissAdministratorWithChatId:(int64_t)chatId userId:(int64_t)userId completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setMemberRestrictedWithChatId:(int64_t)chatId userId:(int64_t)userId permissions:(TDChatPermissions *)permissions completion:(void (^)(TDError *_Nullable error))completion;
+ (void)setMemberLeftWithChatId:(int64_t)chatId userId:(int64_t)userId completion:(void (^)(TDError *_Nullable error))completion;
+ (void)deleteMessagesFromMemberWithChatId:(int64_t)chatId userId:(int64_t)userId completion:(void (^)(TDError *_Nullable error))completion;

@end

#import "TGGroupService+Facade.h"
