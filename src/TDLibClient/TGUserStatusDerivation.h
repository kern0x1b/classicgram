#import <Foundation/Foundation.h>

@class TDEmojiStatus;
@class TDEmojiStatuses;
@class TDUserStatus;
@class TDVerificationStatus;

NS_ASSUME_NONNULL_BEGIN

@interface TGUserPresence : NSObject

@property (nonatomic, readonly, copy) NSString *text;
@property (nonatomic, readonly) BOOL isOnline;
@property (nonatomic, readonly) BOOL isApproximate;
@property (nonatomic, readonly) BOOL hiddenByMyPrivacy;
@property (nonatomic, readonly) int32_t wasOnline;
@property (nonatomic, readonly) int32_t expires;
@property (nonatomic, readonly) NSInteger rank;

+ (instancetype)presenceForStatus:(nullable TDUserStatus *)status;
- (nullable NSString *)hiddenHint;

@end

@interface TGPeerBadges : NSObject

@property (nonatomic, readonly) BOOL isVerified;
@property (nonatomic, readonly) BOOL isScam;
@property (nonatomic, readonly) BOOL isFake;
@property (nonatomic, readonly) BOOL isPremium;

+ (instancetype)badgesWithVerification:(nullable TDVerificationStatus *)verification
							 isPremium:(BOOL)isPremium;
+ (instancetype)badgesWithVerified:(BOOL)isVerified scam:(BOOL)isScam fake:(BOOL)isFake premium:(BOOL)isPremium;

@end

int64_t TGEmojiStatusCustomEmojiId(TDEmojiStatus *_Nullable status);
NSString *_Nullable TGEmojiStatusGiftTitle(TDEmojiStatus *_Nullable status);
NSArray<NSNumber *> *TGEmojiStatusesCustomEmojiIds(TDEmojiStatuses *statuses);
TDEmojiStatus *_Nullable TGEmojiStatusForCustomEmoji(int64_t customEmojiId, int32_t expirationDate);

NSArray<NSNumber *> *TGUserStatusMergePickableEmojiIds(NSArray<NSNumber *> *themedIds,
	NSArray<NSNumber *> *recentIds,
	NSArray<NSNumber *> *defaultIds,
	NSUInteger cap);

NSDictionary *TGUserStatusInfo(NSDictionary *status);

NS_ASSUME_NONNULL_END
