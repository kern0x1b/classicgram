#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

BOOL TGMsgLooksLikeMp3(NSString *mimeType, NSString *fileName);
@class TDMessage;
NSString * _Nullable TGMsgNotificationSoundPath(TDMessage *message);
NSDictionary * _Nullable TGMsgBrief(TDMessage * _Nullable message);

@class TDMessageSendOptions;
@class TDTextEntity;

TDMessageSendOptions *TGMsgSendOptions(NSDictionary *_Nullable options);

@class TDAvailableReactions;
BOOL TGMsgCanReactTo(TDAvailableReactions * _Nullable reactions);

NSArray *TGCustomEmojiRunsFromEntities(NSArray<TDTextEntity *> * _Nullable entities, NSString *text);
NSArray *TGMentionNameRunsFromEntities(NSArray<TDTextEntity *> * _Nullable entities, NSString *text);

@class TGFlattenContext;
@class TDPollVoter;
@class TDPublicForwards;
@class TGPublicForward;

NSArray<TGPublicForward *> *TGFlattenPublicForwards(TDPublicForwards *result);

NSDictionary *TGFlattenMessage(NSDictionary *message, TGFlattenContext *context);

@class TDQuickReplyMessage;

NSArray *TGFlattenQuickReplyMessages(NSArray<TDQuickReplyMessage *> *messages);
TDQuickReplyMessage *TGQuickReplyMessageOf(NSDictionary *entry);

BOOL TGPollVoterIsChat(TDPollVoter *voter);
int64_t TGPollVoterId(TDPollVoter *voter);

NS_ASSUME_NONNULL_END
