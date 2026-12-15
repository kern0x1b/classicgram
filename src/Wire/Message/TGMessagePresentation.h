#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@class TDMessage;
@class TDMessageCall;
@class TDMessageContent;
@class TDLocation;
@class TDMessageGroupCall;
@class TDMessageSendingState;
@class TGFlattenContext;
@class TDLinkPreviewOptions;

NSString *TGServiceCallTitle(TDMessageCall *call, BOOL mine);
NSString *TGServiceGroupCallTitle(TDMessageGroupCall *call, BOOL mine);
NSString *TGRichMessageTitle(TDMessageContent *content);
NSString *_Nullable TGSendFailureMessage(TDMessageSendingState *_Nullable sendingState, BOOL slowModeActiveForChat);

@interface TGMessagePresentation : NSObject

@property (nonatomic, readonly) TDMessage *message;
@property (nonatomic, readonly, copy) NSDictionary *flat;
@property (nonatomic, readonly) NSNumber *messageId;
@property (nonatomic, readonly) TDMessageContentKind kind;
@property (nonatomic, readonly) NSNumber *date;
@property (nonatomic, readonly) NSString *text;
@property (nonatomic, readonly) NSString *caption;
@property (nonatomic, readonly) NSString *captionText;
@property (nonatomic, readonly) BOOL captionAboveMedia;
@property (nonatomic, readonly, nullable) NSString *callTitle;
@property (nonatomic, readonly) NSInteger callDuration;
@property (nonatomic, readonly) NSTimeInterval destructAt;
@property (nonatomic, readonly) NSInteger livePeriod;
@property (nonatomic, readonly) NSTimeInterval liveExpiresAt;
@property (nonatomic, readonly, nullable) NSString *checklistTitle;
@property (nonatomic, readonly) BOOL checklistCanAdd;
@property (nonatomic, readonly) BOOL checklistCanMark;
@property (nonatomic, readonly) BOOL checklistOthersCanAdd;
@property (nonatomic, readonly) BOOL checklistOthersCanMark;
@property (nonatomic, readonly, nullable) NSArray *checklistTasks;
@property (nonatomic, readonly) NSArray *richMessageBlocks;
@property (nonatomic, readonly) BOOL richMessageIsFull;
@property (nonatomic, readonly) BOOL richMessageIsRtl;
@property (nonatomic, readonly) NSString *richKicker;
@property (nonatomic, readonly) NSString *richTitle;
@property (nonatomic, readonly) NSString *richSubtitle;
@property (nonatomic, readonly) NSString *richSnippet;
@property (nonatomic, readonly, nullable) NSNumber *richCoverFileId;
@property (nonatomic, readonly, nullable) NSNumber *richCoverW;
@property (nonatomic, readonly, nullable) NSNumber *richCoverH;
@property (nonatomic, readonly) NSString *sendErrorMessage;
@property (nonatomic, readonly) BOOL canRetry;
@property (nonatomic, readonly) BOOL needAnotherReplyQuote;
@property (nonatomic, readonly) BOOL needDropReply;
@property (nonatomic, readonly) int64_t requiredPaidMessageStarCount;
@property (nonatomic, readonly, nullable) NSNumber *replyId;
@property (nonatomic, readonly) int64_t replyChatId;
@property (nonatomic, readonly) NSString *replyText;
@property (nonatomic, readonly) NSString *replyKindLabel;
@property (nonatomic, readonly) NSString *replyAuthor;
@property (nonatomic, readonly) BOOL replyIsFragment;
@property (nonatomic, readonly) NSString *forwardFrom;
@property (nonatomic, readonly) int64_t forwardUserId;
@property (nonatomic, readonly) int64_t forwardChatId;
@property (nonatomic, readonly) int64_t forwardMessageId;
@property (nonatomic, readonly) NSArray *reactionChips;
@property (nonatomic, readonly) NSString *reactions;
@property (nonatomic, readonly) BOOL isService;
@property (nonatomic, readonly) BOOL serviceNamesAuthor;
@property (nonatomic, readonly) NSString *serviceActor;
@property (nonatomic, readonly) BOOL hasSpoiler;
@property (nonatomic, readonly, nullable) NSString *restrictionReason;
@property (nonatomic, readonly, nullable) NSDictionary *minithumbnail;
@property (nonatomic, readonly, nullable) TDLocation *location;
@property (nonatomic, readonly) NSString *albumId;
@property (nonatomic, readonly) int64_t effectId;
@property (nonatomic, readonly) NSArray *commentReplierIds;
@property (nonatomic, readonly) NSString *giftCode;
@property (nonatomic, readonly, nullable) TDLinkPreviewOptions *linkPreviewOptions;
@property (nonatomic, readonly) NSString *factCheckText;

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat context:(TGFlattenContext *)context;
+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat context:(TGFlattenContext *)context;
+ (nullable instancetype)presentationOfMessage:(nullable TDMessage *)message context:(TGFlattenContext *)context;
+ (NSArray<TGMessagePresentation *> *)presentationsOfMessages:(NSArray<TDMessage *> *)messages context:(TGFlattenContext *)context;

@end

NS_ASSUME_NONNULL_END
