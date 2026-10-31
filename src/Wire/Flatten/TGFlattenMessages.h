#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary * _Nullable TGMsgBrief(NSDictionary * _Nullable m);

BOOL TGMsgLooksLikeMp3(NSString *mimeType, NSString *fileName);
@class TDMessage;
NSString * _Nullable TGMsgNotificationSoundPath(TDMessage *message);

@class TDMessageSendOptions;
@class TDTextEntity;

TDMessageSendOptions *TGMsgSendOptions(NSDictionary *_Nullable options);

@class TDAvailableReactions;
BOOL TGMsgCanReactTo(TDAvailableReactions * _Nullable reactions);

NSArray *TGCustomEmojiRunsFromEntities(NSArray<TDTextEntity *> * _Nullable entities, NSString *text);
NSArray *TGMentionNameRunsFromEntities(NSArray<TDTextEntity *> * _Nullable entities, NSString *text);

@class TGFlattenContext;
@class TDPollVoter;
@class TDMessageLinkInfo;
@class TDPublicForwards;

NSArray *TGFlattenPublicForwards(TDPublicForwards *result);

NSDictionary *TGMessageLinkTargetFromInfo(TDMessageLinkInfo *info);

NSDictionary *TGFlattenMessage(NSDictionary *message, TGFlattenContext *context);

@class TDQuickReplyMessage;

NSArray *TGFlattenQuickReplyMessages(NSDictionary *result);
TDQuickReplyMessage *TGQuickReplyMessageOf(NSDictionary *entry);

BOOL TGPollVoterIsChat(TDPollVoter *voter);
int64_t TGPollVoterId(TDPollVoter *voter);

NS_ASSUME_NONNULL_END
