#import "TGClient.h"
#import "TGUserStatusDerivation.h"

@class TDChat;
@class TDUpdateAccentColors;
@class TDUpdateProfileAccentColors;
@class TDUser;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGAccentColorCatalogDidChangeNotification;

@interface TGClient (UserStatus)

#pragma mark - chat lifecycle

- (void)openChat:(int64_t)chatId;

- (void)closeChat:(int64_t)chatId;

#pragma mark - last seen

- (void)statusInfoForUser:(int64_t)userId
			   completion:(void (^ _Nullable)(TGUserPresence *_Nullable presence))completion;

- (nullable TGUserPresence *)cachedPresenceForUserId:(int64_t)userId;
- (nullable TDUser *)cachedUserForUserId:(int64_t)userId;

- (void)setSelfOnline:(BOOL)online;

- (void)groupOnlineSummaryForChat:(int64_t)chatId
					   completion:(void (^ _Nullable)(NSString *text, NSInteger members, NSInteger online))completion;

#pragma mark - emoji status

- (void)emojiStatusForUser:(int64_t)userId
				completion:(void (^ _Nullable)(TGEmojiBadge *_Nullable badge))completion;

- (void)emojiStatusForChat:(int64_t)chatId
				completion:(void (^ _Nullable)(TGEmojiBadge *_Nullable badge))completion;

#pragma mark - bot verification badge

- (void)botVerificationForUser:(int64_t)userId
					completion:(void (^ _Nullable)(TGEmojiBadge *_Nullable badge))completion;

- (void)botVerificationForChat:(int64_t)chatId
					completion:(void (^ _Nullable)(TGEmojiBadge *_Nullable badge))completion;

- (void)clearRecentEmojiStatusesWithCompletion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)pickableEmojiStatusIconsWithCompletion:(void (^ _Nullable)(NSArray<TGEmojiBadge *> *icons))completion;

- (void)pickableChatEmojiStatusIconsForChat:(int64_t)chatId
								  completion:(void (^ _Nullable)(NSArray<TGEmojiBadge *> *icons))completion;

- (void)setMyEmojiStatusCustomEmojiId:(int64_t)customEmojiId
					   expirationDate:(int32_t)expirationDate
						   completion:(void (^ _Nullable)(BOOL ok, NSString *error))completion;

- (void)setChatEmojiStatusCustomEmojiId:(int64_t)customEmojiId
						 expirationDate:(int32_t)expirationDate
								forChat:(int64_t)chatId
							 completion:(void (^ _Nullable)(BOOL ok, NSString *error))completion;

#pragma mark - badges

- (void)badgesForUser:(int64_t)userId
		   completion:(void (^ _Nullable)(TGPeerBadges *badges))completion;

- (void)badgesForChat:(int64_t)chatId
		   completion:(void (^ _Nullable)(TGPeerBadges *badges))completion;

#pragma mark - accent colours

- (void)accentColorsForChat:(int64_t)chatId
				 completion:(void (^ _Nullable)(TDChat *_Nullable chat))completion;

- (void)myAccentColorsWithCompletion:(void (^ _Nullable)(TDUser *_Nullable me))completion;

+ (NSNumber *)rgbForAccentColorId:(NSInteger)colorId;

- (NSNumber *)cachedAccentRgbForSenderId:(int64_t)senderId;

+ (nullable NSArray *)profileGradientForColorId:(NSInteger)colorId;

+ (NSArray *)pickableAccentColorIds;

+ (NSArray *)pickableProfileAccentColorIds;

- (void)handleUpdateAccentColors:(TDUpdateAccentColors *)update;

- (void)handleUpdateProfileAccentColors:(TDUpdateProfileAccentColors *)update;

- (void)setMyAccentColorId:(NSInteger)colorId
	backgroundCustomEmojiId:(int64_t)customEmojiId
				 completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setMyProfileAccentColorId:(NSInteger)colorId
		  backgroundCustomEmojiId:(int64_t)customEmojiId
					   completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setChatAccentColorId:(NSInteger)colorId
	 backgroundCustomEmojiId:(int64_t)customEmojiId
					 forChat:(int64_t)chatId
				  completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setChatProfileAccentColorId:(NSInteger)colorId
			backgroundCustomEmojiId:(int64_t)customEmojiId
							forChat:(int64_t)chatId
						 completion:(void (^ _Nullable)(BOOL ok))completion;

#pragma mark - account switch

- (void)resetUserStatusCachesForAccountSwitch;

@end

NS_ASSUME_NONNULL_END
