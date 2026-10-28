#import <Foundation/Foundation.h>

@class TDCallbackQueryAnswer;
@class TDBotCommand;
@class TDBotVerificationParameters;
@class TDChat;
@class TDChatAdministratorRights;
@class TDInlineQueryResults;
@class TDInternalLinkType;
@class TDMessageSender;
@class TDUser;
@class TDUserFullInfo;

NS_ASSUME_NONNULL_BEGIN

NSArray *TGBotCommandsFromList(NSArray<TDBotCommand *> *_Nullable commands);
NSDictionary *_Nullable TGBotInfoFromFullInfo(TDUserFullInfo *_Nullable full);
NSDictionary *_Nullable TGBotVerificationParameters(TDBotVerificationParameters *_Nullable parameters);
NSDictionary *TGBotAdminRightsDictionary(TDChatAdministratorRights *_Nullable rights);
TDChatAdministratorRights *TGBotAdminRightsRequest(NSDictionary *_Nullable rights);
NSDictionary *_Nullable TGBotStartLinkInfo(TDInternalLinkType *_Nullable type);
NSDictionary *TGBotInlineQueryResults(TDInlineQueryResults *results);
NSDictionary *TGBotUserSummary(TDUser *user);
NSString *TGBotUsername(TDUser *user);
NSDictionary *_Nullable TGBotVerificationTarget(TDChat *_Nullable chat);
TDMessageSender *TGBotVerifiedSender(int64_t targetId, BOOL isChat);
NSDictionary *_Nullable TGBotCallbackAnswer(TDCallbackQueryAnswer *_Nullable answer);

NS_ASSUME_NONNULL_END
