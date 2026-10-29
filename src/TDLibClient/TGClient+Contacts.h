#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

@class TDUser;
@class TDError;
@class TDBirthdate;
@class TDUpdateContactCloseBirthdays;

extern NSString *const TGContactsDidChangeNotification;
extern NSString *const TGCloseBirthdaysDidChangeNotification;

@interface TGClient (Contacts)

#pragma mark - contact list

- (void)searchContacts:(NSString *)query
				 limit:(NSInteger)limit
			completion:(void (^ _Nullable)(NSArray * _Nullable users, TDError * _Nullable error))completion;

- (void)addContactWithUserId:(int64_t)userId
					   phone:(NSString *)phone
				   firstName:(NSString *)firstName
					lastName:(NSString *)lastName
			sharePhoneNumber:(BOOL)share
				  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)importContactWithPhone:(NSString *)phone
					 firstName:(NSString *)firstName
					  lastName:(NSString *)lastName
					completion:(void (^ _Nullable)(int64_t userId, TDError * _Nullable error))completion;

- (void)removeContacts:(NSArray *)userIds completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)sharePhoneNumberWithUser:(int64_t)userId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)contactFlagsForUser:(int64_t)userId
				 completion:(void (^ _Nullable)(NSDictionary * _Nullable flags, TDError * _Nullable error))completion;

#pragma mark - address book

- (void)syncImportedContacts:(NSArray *)contacts
				  completion:(void (^ _Nullable)(NSArray * _Nullable userIds, TDError * _Nullable error))completion;

- (void)importContacts:(NSArray *)contacts
			completion:(void (^ _Nullable)(NSArray * _Nullable userIds, TDError * _Nullable error))completion;

- (void)importedContactCountWithCompletion:(void (^ _Nullable)(NSInteger count, TDError * _Nullable error))completion;

- (void)clearImportedContactsWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - finding people

- (void)userForToken:(NSString *)token
		  completion:(void (^_Nullable)(TDUser *_Nullable user, TDError *_Nullable error))completion;

- (void)userForUsername:(NSString *)username
			 completion:(void (^_Nullable)(TDUser *_Nullable user, TDError *_Nullable error))completion;

- (void)userForPhoneNumber:(NSString *)phoneNumber
				 onlyLocal:(BOOL)onlyLocal
				completion:(void (^_Nullable)(TDUser *_Nullable user, TDError *_Nullable error))completion;

- (void)userIdForUsername:(NSString *)username
			   completion:(void (^ _Nullable)(int64_t userId, TDError * _Nullable error))completion;

- (void)businessBotEligibilityForUserId:(int64_t)userId
							 completion:(void (^ _Nullable)(BOOL isBot, BOOL canConnectToBusiness, TDError * _Nullable error))completion;

- (void)myContactLinkWithCompletion:(void (^ _Nullable)(NSString * _Nullable url, NSInteger expiresIn, TDError * _Nullable error))completion;

#pragma mark - close friends

- (void)contactCloseFriendsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable users, TDError * _Nullable error))completion;

- (void)setCloseFriends:(NSArray *)userIds completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - own usernames

- (void)myUsernamesWithCompletion:(void (^ _Nullable)(NSDictionary * _Nullable usernames, TDError * _Nullable error))completion;

- (void)checkUsernameAvailable:(NSString *)username
					completion:(void (^ _Nullable)(NSString * _Nullable status, TDError * _Nullable error))completion;

#pragma mark - profile photos

- (void)profilePhotosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^ _Nullable)(NSArray * _Nullable photos, NSInteger total, TDError * _Nullable error))completion;

- (void)setPersonalPhotoAtPath:(NSString *)path
					   forUser:(int64_t)userId
					   suggest:(BOOL)suggest
					completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)removePersonalPhotoForUser:(int64_t)userId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

#pragma mark - birthdays

- (void)setMyBirthdateDay:(NSInteger)day
					month:(NSInteger)month
					 year:(NSInteger)year
			   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)suggestBirthdateToUser:(int64_t)userId
						   day:(NSInteger)day
						 month:(NSInteger)month
						  year:(NSInteger)year
					completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)birthdateForUser:(int64_t)userId
			  completion:(void (^_Nullable)(TDBirthdate *_Nullable birthdate, TDError *_Nullable error))completion;

- (void)hideContactCloseBirthdays;
- (void)handleUpdateContactCloseBirthdays:(TDUpdateContactCloseBirthdays *)update;

#pragma mark - profile extras

- (void)noteForUser:(int64_t)userId
		 completion:(void (^ _Nullable)(NSString * _Nullable note, TDError * _Nullable error))completion;

- (void)setNote:(NSString *)note
		forUser:(int64_t)userId
	 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)groupsInCommonWithUser:(int64_t)userId
					completion:(void (^ _Nullable)(NSArray * _Nullable chats, TDError * _Nullable error))completion;

- (void)suitablePersonalChatsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable chats, TDError * _Nullable error))completion;

- (void)personalChatForUser:(int64_t)userId
				 completion:(void (^ _Nullable)(int64_t chatId, TDError * _Nullable error))completion;

- (void)giftEligibilityForUser:(int64_t)userId
					 completion:(void (^ _Nullable)(BOOL acceptsGifts, BOOL acceptsPremiumGift, TDError * _Nullable error))completion;

#pragma mark - support

- (void)isUserBlocked:(int64_t)userId
		   completion:(void (^ _Nullable)(BOOL blocked, TDError * _Nullable error))completion;

- (void)contactsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable users, TDError * _Nullable error))completion;

- (void)privateChatWithUser:(int64_t)userId
				 completion:(void (^ _Nullable)(int64_t chatId, TDError * _Nullable error))completion;

- (void)supportChatWithCompletion:(void (^ _Nullable)(int64_t chatId, NSString * _Nullable title, TDError * _Nullable error))completion;

- (void)canSendMessageToUser:(int64_t)userId
				  completion:(void (^ _Nullable)(BOOL canSend, BOOL isPaid, NSInteger starCount, NSString * _Nullable blockReason, TDError * _Nullable error))completion;

- (void)userForPhone:(NSString *)phone
		  completion:(void (^_Nullable)(TDUser *_Nullable user, TDError *_Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
