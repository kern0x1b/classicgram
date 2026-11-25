#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDChat;
@class TDFile;
@class TDMessage;
@class TDMessageInteractionInfo;

@interface TGFlattenContext : NSObject

@property (nonatomic, assign) int64_t myUserId;
@property (nonatomic, assign) BOOL ignoresSensitiveContentRestrictions;
@property (nonatomic, assign) NSTimeInterval now;
@property (nonatomic, strong) NSDictionary<NSNumber *, TDChat *> *chatsById;
@property (nonatomic, copy) NSDictionary<NSNumber *, NSNumber *> *slowModeDelayByChatId;

@property (nonatomic, copy) NSString * (^userName)(int64_t userId);
@property (nonatomic, copy) NSString * (^botServiceText)(TDMessage *message);
@property (nonatomic, copy) NSString * (^secretServiceText)(TDMessage *message);
@property (nonatomic, copy) void (^rememberFileState)(TDFile *file);
@property (nonatomic, copy) NSArray * (^reactionChips)(TDMessageInteractionInfo *interactionInfo, int64_t chatId);
@property (nonatomic, copy) NSString * (^reactionSummary)(NSArray *chips);

@end

NSData *TGCliBase64(id value);

NSTimeInterval TGDestructDeadlineFromRemaining(NSTimeInterval remainingSeconds, NSTimeInterval now);
NSTimeInterval TGRemainingSecondsUntilDestruct(NSTimeInterval deadline, NSTimeInterval now);

NS_ASSUME_NONNULL_END
