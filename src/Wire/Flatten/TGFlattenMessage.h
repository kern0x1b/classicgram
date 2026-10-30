#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDChat;
@class TDMessage;
@class TDMessageCall;
@class TDMessageGroupCall;
@class TDMessageInteractionInfo;

@interface TGFlattenContext : NSObject

@property (nonatomic, assign) int64_t myUserId;
@property (nonatomic, assign) BOOL ignoresSensitiveContentRestrictions;
@property (nonatomic, assign) NSTimeInterval now;
@property (nonatomic, copy) NSDictionary<NSNumber *, TDChat *> *chatsById;
@property (nonatomic, copy) NSDictionary<NSNumber *, NSNumber *> *slowModeDelayByChatId;

@property (nonatomic, copy) NSString * (^userName)(int64_t userId);
@property (nonatomic, copy) NSString * (^botServiceText)(TDMessage *message);
@property (nonatomic, copy) NSString * (^secretServiceText)(TDMessage *message);
@property (nonatomic, copy) void (^rememberFileState)(NSDictionary *file);
@property (nonatomic, copy) NSArray * (^reactionChips)(TDMessageInteractionInfo *interactionInfo, int64_t chatId);
@property (nonatomic, copy) NSString * (^reactionSummary)(NSArray *chips);

@end

NSData *TGCliBase64(id value);

NSTimeInterval TGDestructDeadlineFromRemaining(NSTimeInterval remainingSeconds, NSTimeInterval now);
NSTimeInterval TGRemainingSecondsUntilDestruct(NSTimeInterval deadline, NSTimeInterval now);

NSDictionary *TGFlattenMessage(NSDictionary *message, TGFlattenContext *context);
NSString *TGServiceUserName(TGFlattenContext *context, int64_t userId);
NSString *TGServiceTitleForChat(TGFlattenContext *context, int64_t chatId);
NSString *TGServiceLine(TGFlattenContext *context, TDMessage *message, NSString *ctype,
	NSString *actor, BOOL named, BOOL mine, BOOL isChannel, BOOL isSecretChat);
NSString *TGMessagePreview(TDMessage *message, TGFlattenContext *context);
NSString *TGServiceTimeWords(NSInteger seconds);
NSString *TGServiceCallLine(TDMessageCall *call, BOOL mine);
NSString *TGServiceGroupCallLine(TDMessageGroupCall *call, BOOL mine);
BOOL TGDrawableMessageKind(NSString *ctype);
NSString *TGUnsupportedMessageTextValue(void);

@class TDMessageContent;
NSString *_Nullable TGMessageContentKindLabel(TDMessageContent *_Nullable content);
NSString *_Nullable TGMessageKindLabel(NSString *_Nullable kind);

NSString *_Nullable TGPinnedDescriptorForContentKind(NSString *kind);
NSString *_Nullable TGComposePinnedNotice(NSString *actor, NSString *_Nullable descriptor);

NS_ASSUME_NONNULL_END
