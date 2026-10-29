#import <Foundation/Foundation.h>
#import "TDLib.h"

@class TDFormattedText;
@class TDInputChecklistTask;
@class TDInputMessageReplyTo;
@class TDInputMessageText;
@class TDMessageContent;
@class TDMessageSchedulingState;
@class TDTextEntity;

NS_ASSUME_NONNULL_BEGIN

BOOL TGMessagesContainsMessageId(NSArray *messages, int64_t messageId);

TDFormattedText *TGMessagesPlainFormattedText(NSString *text);
TDFormattedText *TGMessagesFormattedText(NSString *_Nullable text, NSArray *_Nullable wireEntities);
NSArray<TDTextEntity *> *TGMessagesTypedEntities(NSArray *_Nullable wireEntities);
NSArray *TGMessagesWireEntities(NSArray<TDTextEntity *> *_Nullable typedEntities);
TDInputMessageText *TGMessagesTextContent(NSString *_Nullable text, NSArray *_Nullable wireEntities, BOOL clearDraft);
TDInputMessageReplyTo *_Nullable TGMessagesReplyTo(int64_t replyToId, NSString *_Nullable quoteText,
	NSArray *_Nullable wireQuoteEntities, NSInteger quotePosition);
NSArray<TDInputChecklistTask *> * _Nullable TGMessagesInputChecklistTasks(NSArray *tasks);
TDMessageSchedulingState *TGMessagesSchedulingState(BOOL whenOnline, NSTimeInterval sendDate);
TDFormattedText *_Nullable TGMessageContentText(TDMessageContent *_Nullable content);
TDFormattedText *_Nullable TGMessageContentCaption(TDMessageContent *_Nullable content);

NSString *TGQuickReplyContentLabel(TDMessageContentKind kind);
NSString *TGQuickReplyPreview(TDQuickReplyMessage *_Nullable message);

NS_ASSUME_NONNULL_END
