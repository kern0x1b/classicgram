#import <Foundation/Foundation.h>

@class TDEmojiStatus;
@class TDSticker;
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

@interface TGEmojiBadge : NSObject

@property (nonatomic, readonly) int64_t customEmojiId;
@property (nonatomic, readonly) int32_t expires;
@property (nonatomic, readonly, copy) NSString *giftTitle;
@property (nonatomic, readonly, copy) NSString *emoji;
@property (nonatomic, readonly) int64_t thumbFileId;
@property (nonatomic, readonly) int64_t stickerFileId;
@property (nonatomic, readonly) BOOL isTgs;
@property (nonatomic, copy, nullable) NSString *botName;
@property (nonatomic, copy, nullable) NSString *verificationDescription;

+ (instancetype)badgeWithCustomEmojiId:(int64_t)customEmojiId
							   expires:(int32_t)expires
							 giftTitle:(nullable NSString *)giftTitle
							   sticker:(nullable TDSticker *)sticker;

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

NSArray<NSNumber *> *TGUserStatusMergePickableEmojiIds(NSArray<NSNumber *> *themedIds,
	NSArray<NSNumber *> *recentIds,
	NSArray<NSNumber *> *defaultIds,
	NSUInteger cap);

NSDictionary *TGUserStatusInfo(NSDictionary *status);

NS_ASSUME_NONNULL_END
