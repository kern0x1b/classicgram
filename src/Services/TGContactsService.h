#import <Foundation/Foundation.h>

@class TDError;
@class TDBirthdate;
@class TDUser;
@class TGEmojiBadge;
@class TGPeerBadges;
@class TGUserPresence;

@interface TGContactsService : NSObject

+ (NSDictionary *)me;

+ (void)contactsWithCompletion:(void (^)(NSArray *users, TDError *error))completion;

+ (void)searchContacts:(NSString *)query
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray *users, TDError *error))completion;

+ (void)addContactWithUserId:(int64_t)userId
					   phone:(NSString *)phone
				   firstName:(NSString *)firstName
					lastName:(NSString *)lastName
			sharePhoneNumber:(BOOL)share
				  completion:(void (^)(TDError *error))completion;

+ (void)removeContacts:(NSArray *)userIds completion:(void (^)(TDError *error))completion;

+ (void)userForPhone:(NSString *)phone completion:(void (^)(TDUser *user, TDError *error))completion;

+ (void)importContactWithPhone:(NSString *)phone
					 firstName:(NSString *)firstName
					  lastName:(NSString *)lastName
					completion:(void (^)(int64_t userId, TDError *error))completion;

+ (void)sharePhoneNumberWithUser:(int64_t)userId completion:(void (^)(TDError *error))completion;

+ (void)userIdForUsername:(NSString *)username completion:(void (^)(int64_t userId, TDError *error))completion;

+ (void)businessBotEligibilityForUserId:(int64_t)userId
							 completion:(void (^)(BOOL isBot, BOOL canConnectToBusiness, TDError *error))completion;

+ (void)contactFlagsForUser:(int64_t)userId
				 completion:(void (^)(NSDictionary *flags, TDError *error))completion;

+ (void)syncImportedContacts:(NSArray *)contacts
				  completion:(void (^)(NSArray *userIds, TDError *error))completion;

+ (void)importContacts:(NSArray *)contacts
			completion:(void (^)(NSArray *userIds, TDError *error))completion;

+ (void)importedContactCountWithCompletion:(void (^)(NSInteger count, TDError *error))completion;

+ (void)clearImportedContactsWithCompletion:(void (^)(TDError *error))completion;

+ (void)userForToken:(NSString *)token
		  completion:(void (^)(TDUser *user, TDError *error))completion;

+ (void)myContactLinkWithCompletion:(void (^)(NSString *url, NSInteger expiresIn, TDError *error))completion;
+ (void)resolveContactQRCode:(NSString *)payload
				  completion:(void (^)(TDUser *user, BOOL recognizedCode, TDError *error))completion;

+ (void)contactCloseFriendsWithCompletion:(void (^)(NSArray *users, TDError *error))completion;

+ (void)myUsernamesWithCompletion:(void (^)(NSDictionary *usernames, TDError *error))completion;

+ (void)setMyBirthdateDay:(NSInteger)day
					month:(NSInteger)month
					 year:(NSInteger)year
			   completion:(void (^)(TDError *error))completion;

+ (void)suggestBirthdateToUser:(int64_t)userId
						   day:(NSInteger)day
						 month:(NSInteger)month
						  year:(NSInteger)year
					completion:(void (^)(TDError *error))completion;

+ (void)birthdateForUser:(int64_t)userId
			  completion:(void (^)(TDBirthdate *birthdate, TDError *error))completion;

+ (void)badgesForUser:(int64_t)userId
		   completion:(void (^)(TGPeerBadges *badges))completion;

+ (int)secretChatIdForChat:(int64_t)chatId;

+ (void)createSecretChatWithUser:(int64_t)userId
					  completion:(void (^)(NSDictionary *info, TDError *error))completion;

+ (void)openSecretChatId:(int)secretChatId
			  completion:(void (^)(int64_t chatId, TDError *error))completion;

+ (void)privateChatWithUser:(int64_t)userId completion:(void (^)(int64_t chatId, TDError *error))completion;

+ (BOOL)isSecretChat:(int64_t)chatId;

+ (void)isUserBlocked:(int64_t)userId completion:(void (^)(BOOL blocked, TDError *error))completion;

+ (void)noteForUser:(int64_t)userId completion:(void (^)(NSString *note, TDError *error))completion;

+ (void)setNote:(NSString *)note forUser:(int64_t)userId completion:(void (^)(TDError *error))completion;

+ (void)personalChatForUser:(int64_t)userId completion:(void (^)(int64_t chatId, TDError *error))completion;

+ (void)giftEligibilityForUser:(int64_t)userId
					 completion:(void (^)(BOOL acceptsGifts, BOOL acceptsPremiumGift, TDError *error))completion;

+ (void)profilePhotosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *photos, NSInteger total, TDError *error))completion;

+ (void)groupsInCommonWithUser:(int64_t)userId
					completion:(void (^)(NSArray *chats, TDError *error))completion;

+ (void)removePersonalPhotoForUser:(int64_t)userId completion:(void (^)(TDError *error))completion;

+ (void)setPersonalPhotoAtPath:(NSString *)path
					   forUser:(int64_t)userId
					   suggest:(BOOL)suggest
					completion:(void (^)(TDError *error))completion;

+ (void)emojiStatusForUser:(int64_t)userId
				completion:(void (^)(TGEmojiBadge *badge))completion;

+ (void)emojiStatusForChat:(int64_t)chatId
				completion:(void (^)(TGEmojiBadge *badge))completion;

+ (void)botVerificationForUser:(int64_t)userId
					completion:(void (^)(TGEmojiBadge *badge))completion;

+ (void)botVerificationForChat:(int64_t)chatId
					completion:(void (^)(TGEmojiBadge *badge))completion;

+ (void)badgesForChat:(int64_t)chatId
		   completion:(void (^)(TGPeerBadges *badges))completion;

+ (void)statusInfoForUser:(int64_t)userId
			   completion:(void (^)(TGUserPresence *presence))completion;

+ (void)groupOnlineSummaryForChat:(int64_t)chatId
					   completion:(void (^)(NSString *text, NSInteger members,
									  NSInteger online))completion;

+ (NSString *)userStatusDidChangeNotificationName;

+ (NSString *)contactsDidChangeNotificationName;

@end
