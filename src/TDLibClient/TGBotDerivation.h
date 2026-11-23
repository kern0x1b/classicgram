#import <Foundation/Foundation.h>

@class TDBotCommand;
@class TDChat;
@class TDChatAdministratorRights;
@class TDError;
@class TDMessageSender;
@class TDUser;

NS_ASSUME_NONNULL_BEGIN

NSArray *TGBotCommandsFromList(NSArray<TDBotCommand *> *_Nullable commands);
NSDictionary *_Nullable TGBotAdminRightsDictionary(TDChatAdministratorRights *_Nullable rights);
TDChatAdministratorRights *_Nullable TGBotAdminRightsRequest(NSDictionary *_Nullable rights);
NSDictionary *TGBotUserSummary(TDUser *user);
NSString *_Nullable TGBotUsername(TDUser *user);
TDMessageSender *TGBotVerifiedSender(int64_t targetId, BOOL isChat);
int64_t TGBotPrivateUserId(TDChat *_Nullable chat);
int64_t TGBotVerificationTargetId(TDChat *_Nullable chat);
BOOL TGBotVerificationTargetIsChat(TDChat *_Nullable chat);
TDError *TGBotsFailure(NSString *reason);

NS_ASSUME_NONNULL_END
