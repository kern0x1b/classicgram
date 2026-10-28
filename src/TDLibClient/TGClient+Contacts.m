#import "TGClient+ChatManagement.h"
#import "TGClient+Private.h"
#import "TGClient+Contacts.h"
#import "TGClient+TypedAnswer.h"
#import "TGContactDerivation.h"
#import "TGPerfLogging.h"
#import "TGFlattenContacts.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TDOk.h"
#import "TDUser.h"
#import "TDUsernames.h"
#import "TDUserType.h"
#import "TDUserTypeBot.h"
#import "TDRestrictionInfo.h"
#import "TDUserFullInfo.h"
#import "TDGiftSettings.h"
#import "TDAcceptedGiftTypes.h"
#import "TDBlockList.h"
#import "TDChat.h"
#import "TDChatType.h"
#import "TDChatTypePrivate.h"
#import "TDChats.h"
#import "TDUsers.h"
#import "TDUserLink.h"
#import "TDChatPhotos.h"
#import "TDChatPhoto.h"
#import "TDPhotoSize.h"
#import "TDFile.h"
#import "TDCount.h"
#import "TDImportedContacts.h"
#import "TDImportedContact.h"
#import "TDCheckChatUsernameResult.h"
#import "TDCanSendMessageToUserResult.h"
#import "TDCanSendMessageToUserResultUserHasPaidMessages.h"
#import "TDBirthdate.h"
#import "TDFormattedText.h"
#import "TDInputChatPhotoStatic.h"
#import "TDInputFileLocal.h"
#import "TDSuggestUserProfilePhoto.h"
#import "TDSetUserPersonalProfilePhoto.h"
#import "TDSetBirthdate.h"
#import "TDSuggestUserBirthdate.h"
#import "TDSetUserNote.h"
#import "TDAddContact.h"
#import "TDRemoveContacts.h"
#import "TDSharePhoneNumber.h"
#import "TDImportContacts.h"
#import "TDChangeImportedContacts.h"
#import "TDGetImportedContactCount.h"
#import "TDClearImportedContacts.h"
#import "TDSearchContacts.h"
#import "TDSearchUserByToken.h"
#import "TDSearchUserByPhoneNumber.h"
#import "TDSearchPublicChat.h"
#import "TDCheckChatUsername.h"
#import "TDGetUser.h"
#import "TDGetChat.h"
#import "TDGetUserFullInfo.h"
#import "TDGetUserLink.h"
#import "TDGetCloseFriends.h"
#import "TDSetCloseFriends.h"
#import "TDGetMe.h"
#import "TDGetContacts.h"
#import "TDGetUserProfilePhotos.h"
#import "TDGetGroupsInCommon.h"
#import "TDGetSuitablePersonalChats.h"
#import "TDCreatePrivateChat.h"
#import "TDCanSendMessageToUser.h"
#import "TDHideContactCloseBirthdays.h"

static const NSTimeInterval kContactsFetchRetryAfter = 15.0;

NSString *const TGContactsDidChangeNotification = @"TGContactsDidChangeNotification";
NSString *const TGCloseBirthdaysDidChangeNotification = @"TGCloseBirthdaysDidChangeNotification";

static TDError *TGContactsFailure(NSString *message) {
	return [[TDError alloc] initWithCode:500 message:message];
}

static NSDictionary *TGDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSDictionary *TGContactFlatUserRecord(NSDictionary *wire) {
	NSDictionary *flat = TGFlatUser(wire);
	if (!flat)
		return nil;
	NSDictionary *status = TGUserStatusInfo(wire[@"status"]);
	NSMutableDictionary *merged = [flat mutableCopy];
	merged[@"isOnline"] = status[@"isOnline"];
	merged[@"statusText"] = status[@"text"];
	merged[@"statusRank"] = status[@"rank"];
	return merged;
}

static NSArray *TGContactImportedContactsFrom(NSArray *contacts) {
	NSMutableArray *out = [NSMutableArray array];
	for (NSDictionary *entry in contacts) {
		NSString *phone = entry[@"phone"];
		if (!phone.length)
			phone = entry[@"phone_number"];
		if (!phone.length)
			continue;
		[out addObject:[[TDImportedContact alloc] initWithPhoneNumber:phone
															firstName:entry[@"first_name"]
															 lastName:entry[@"last_name"]
																 note:nil]];
	}
	return out;
}

@implementation TGClient (Contacts)

#pragma mark - shared plumbing

- (void)tg_fetchUsers:(NSArray *)ids completion:(void (^)(NSArray *, TDError *))completion {
	if (!ids.count) {
		if (completion)
			completion(@[], nil);
		return;
	}
	NSMutableArray *slots = [NSMutableArray arrayWithCapacity:ids.count];
	for (NSUInteger i = 0; i < ids.count; i++)
		[slots addObject:[NSNull null]];

	__block NSUInteger left = ids.count;
	__block TDError *firstError = nil;
	for (NSUInteger i = 0; i < ids.count; i++) {
		NSUInteger index = i;
		[self sendFunction:[[TDGetUser alloc] initWithUserId:[ids[i] longLongValue]]
			typedCompletion:^(TDUser *user, TDError *error) {
				if (error != nil) {
					if (!firstError)
						firstError = error;
				} else {
					NSDictionary *row = TGContactFlatUserRecord(user.rawJSON);
					if (row)
						[slots replaceObjectAtIndex:index withObject:row];
					else if (!firstError)
						firstError = TGContactsFailure(TGStr_Login_UnknownError());
				}
				if (--left > 0)
					return;
				if (completion)
					completion(firstError ? nil : slots, firstError);
			}];
	}
}

- (void)tg_fetchChats:(NSArray *)ids completion:(void (^)(NSArray *, TDError *))completion {
	if (!ids.count) {
		if (completion)
			completion(@[], nil);
		return;
	}
	NSMutableArray *slots = [NSMutableArray arrayWithCapacity:ids.count];
	for (NSUInteger i = 0; i < ids.count; i++)
		[slots addObject:[NSNull null]];

	__block NSUInteger left = ids.count;
	__block TDError *firstError = nil;
	for (NSUInteger i = 0; i < ids.count; i++) {
		NSUInteger index = i;
		[self sendFunction:[[TDGetChat alloc] initWithChatId:[ids[i] longLongValue]]
			typedCompletion:^(TDChat *chat, TDError *error) {
				if (error != nil) {
					if (!firstError)
						firstError = error;
				} else {
					[slots replaceObjectAtIndex:index withObject:@{
						@"id" : @(chat.identifier),
						@"title" : chat.title,
					}];
				}
				if (--left > 0)
					return;
				if (completion)
					completion(firstError ? nil : slots, firstError);
			}];
	}
}

- (void)tg_ok:(TDFunction *)function completion:(void (^)(TDError *))completion {
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)tg_okAndNotify:(TDFunction *)function completion:(void (^)(TDError *))completion {
	[self tg_ok:function completion:^(TDError *error) {
		if (error == nil)
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGContactsDidChangeNotification
							  object:nil];
		if (completion)
			completion(error);
	}];
}

- (void)tg_userFull:(int64_t)userId completion:(void (^)(TDUserFullInfo *, TDError *))completion {
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:userId]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (completion)
				completion(full, error);
		}];
}

- (void)tg_import:(NSArray *)contacts changes:(BOOL)changes completion:(void (^)(NSArray *, TDError *))completion {
	NSArray *payload = TGContactImportedContactsFrom(contacts);
	if (!payload.count) {
		if (completion)
			completion(@[], nil);
		return;
	}
	TDFunction *function = nil;
	if (changes)
		function = [[TDChangeImportedContacts alloc] initWithContacts:payload];
	else
		function = [[TDImportContacts alloc] initWithContacts:payload];
	[self sendFunction:function typedCompletion:^(TDImportedContacts *imported, TDError *error) {
		if (completion)
			completion(error == nil ? imported.userIds : nil, error);
	}];
}

#pragma mark - contact list

- (void)searchContacts:(NSString *)query limit:(NSInteger)limit
			completion:(void (^)(NSArray *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDSearchContacts alloc] initWithQuery:query limit:(int32_t)limit]
		typedCompletion:^(TDUsers *result, TDError *error) {
			if (error != nil) {
				if (completion)
					completion(nil, error);
				return;
			}
			[weakSelf tg_fetchUsers:result.userIds completion:completion];
		}];
}

- (void)addContactWithUserId:(int64_t)userId
					   phone:(NSString *)phone
				   firstName:(NSString *)firstName
					lastName:(NSString *)lastName
			sharePhoneNumber:(BOOL)share
				  completion:(void (^)(TDError *))completion {
	TDImportedContact *contact = [[TDImportedContact alloc] initWithPhoneNumber:phone
																	  firstName:firstName
																	   lastName:lastName
																		   note:nil];
	[self tg_okAndNotify:[[TDAddContact alloc] initWithUserId:userId contact:contact sharePhoneNumber:share]
			  completion:completion];
}

- (void)importContactWithPhone:(NSString *)phone
					 firstName:(NSString *)firstName
					  lastName:(NSString *)lastName
					completion:(void (^)(int64_t, TDError *))completion {
	if (!phone.length) {
		if (completion)
			completion(0, TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self importContacts:@[ @{
		@"phone" : phone,
		@"first_name" : firstName,
		@"last_name" : lastName,
	} ] completion:^(NSArray *userIds, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(0, error);
			return;
		}
		if (!userIds.count) {
			if (completion)
				completion(0, TGContactsFailure(TGStr_Login_UnknownError()));
			return;
		}
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGContactsDidChangeNotification
						  object:nil];
		if (completion)
			completion([userIds[0] longLongValue], nil);
	}];
}

- (void)removeContacts:(NSArray *)userIds completion:(void (^)(TDError *))completion {
	if (!userIds.count) {
		if (completion)
			completion(nil);
		return;
	}
	[self tg_okAndNotify:[[TDRemoveContacts alloc] initWithUserIds:userIds] completion:completion];
}

- (void)sharePhoneNumberWithUser:(int64_t)userId completion:(void (^)(TDError *))completion {
	[self tg_ok:[[TDSharePhoneNumber alloc] initWithUserId:userId] completion:completion];
}

- (void)contactFlagsForUser:(int64_t)userId
				 completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSMutableDictionary *flags = [@{
				@"isContact" : @(user.isContact),
				@"isMutualContact" : @(user.isMutualContact),
				@"isCloseFriend" : @(user.isCloseFriend),
				@"isPremium" : @(user.isPremium),
				@"isSupport" : @(user.isSupport),
				@"isBot" : @(user.type.kind == TDUserTypeKindUserTypeBot),
			} mutableCopy];
			NSString *restrictionReason = user.restrictionInfo.restrictionReason;
			if (restrictionReason)
				flags[@"restrictionReason"] = restrictionReason;
			completion(flags, nil);
		}];
}

#pragma mark - address book

- (void)syncImportedContacts:(NSArray *)contacts
				  completion:(void (^)(NSArray *, TDError *))completion {
	[self tg_import:contacts changes:YES completion:completion];
}

- (void)importContacts:(NSArray *)contacts completion:(void (^)(NSArray *, TDError *))completion {
	[self tg_import:contacts changes:NO completion:completion];
}

- (void)importedContactCountWithCompletion:(void (^)(NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetImportedContactCount alloc] init]
		typedCompletion:^(TDCount *count, TDError *error) {
			if (completion)
				completion(error == nil ? count.count : 0, error);
		}];
}

- (void)clearImportedContactsWithCompletion:(void (^)(TDError *))completion {
	[self tg_ok:[[TDClearImportedContacts alloc] init] completion:completion];
}

#pragma mark - finding people

- (void)userForToken:(NSString *)token completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!token.length) {
		if (completion)
			completion(nil, TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDSearchUserByToken alloc] initWithToken:token]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (completion)
				completion(error == nil ? TGFlatUser(user.rawJSON) : nil, error);
		}];
}

- (void)userForUsername:(NSString *)username completion:(void (^)(NSDictionary *, TDError *))completion {
	[self userIdForUsername:username completion:^(int64_t userId, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(nil, error);
			return;
		}
		[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
			typedCompletion:^(TDUser *user, TDError *userError) {
				if (completion)
					completion(userError == nil ? TGFlatUser(user.rawJSON) : nil, userError);
			}];
	}];
}

- (void)userForPhoneNumber:(NSString *)phoneNumber
				 onlyLocal:(BOOL)onlyLocal
				completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!phoneNumber.length) {
		if (completion)
			completion(nil, TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDSearchUserByPhoneNumber alloc] initWithPhoneNumber:phoneNumber onlyLocal:onlyLocal]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (completion)
				completion(error == nil ? TGFlatUser(user.rawJSON) : nil, error);
		}];
}

- (void)userIdForUsername:(NSString *)username
			   completion:(void (^)(int64_t, TDError *))completion {
	NSString *name = username;
	while ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (!name.length) {
		if (completion)
			completion(0, TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDSearchPublicChat alloc] initWithUsername:name]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(0, error);
				return;
			}
			if (chat.type.kind != TDChatTypeKindChatTypePrivate) {
				completion(0, TGContactsFailure(TGStr_Login_UnknownError()));
				return;
			}
			completion(((TDChatTypePrivate *)chat.type).userId, nil);
		}];
}

- (void)businessBotEligibilityForUserId:(int64_t)userId
							 completion:(void (^)(BOOL, BOOL, TDError *))completion {
	if (!userId) {
		if (completion)
			completion(NO, NO, TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(NO, NO, error);
				return;
			}
			BOOL isBot = user.type.kind == TDUserTypeKindUserTypeBot;
			BOOL canConnect = isBot && ((TDUserTypeBot *)user.type).canConnectToBusiness;
			completion(isBot, canConnect, nil);
		}];
}

- (void)myContactLinkWithCompletion:(void (^)(NSString *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetUserLink alloc] init]
		typedCompletion:^(TDUserLink *link, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, 0, error);
				return;
			}
			completion(link.url.length ? link.url : nil, link.expiresIn, nil);
		}];
}

#pragma mark - close friends

- (void)contactCloseFriendsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetCloseFriends alloc] init]
		typedCompletion:^(TDUsers *result, TDError *error) {
			if (error != nil) {
				if (completion)
					completion(nil, error);
				return;
			}
			[weakSelf tg_fetchUsers:result.userIds completion:completion];
		}];
}

- (void)setCloseFriends:(NSArray *)userIds completion:(void (^)(TDError *))completion {
	[self tg_ok:[[TDSetCloseFriends alloc] initWithUserIds:userIds] completion:completion];
}

#pragma mark - own usernames

- (void)myUsernamesWithCompletion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetMe alloc] init]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			TDUsernames *names = user.usernames;
			if (!names) {
				completion(@{@"active" : @[], @"disabled" : @[], @"editable" : @""}, nil);
				return;
			}
			completion(@{
				@"active" : names.activeUsernames,
				@"disabled" : names.disabledUsernames,
				@"editable" : names.editableUsername,
			}, nil);
		}];
}

- (void)checkUsernameAvailable:(NSString *)username
					completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDCheckChatUsername alloc] initWithChatId:[self savedMessagesChatId] username:username]
		typedCompletion:^(TDCheckChatUsernameResult *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSString *status = TGContactUsernameStatus(result.kind);
			if (!status) {
				completion(nil, TGContactsFailure(TGStr_Login_UnknownError()));
				return;
			}
			completion(status, nil);
		}];
}

#pragma mark - profile photos

- (void)profilePhotosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetUserProfilePhotos alloc] initWithUserId:userId offset:(int32_t)offset limit:(int32_t)limit]
		typedCompletion:^(TDChatPhotos *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, 0, error);
				return;
			}
			NSMutableArray *photos = [NSMutableArray array];
			for (TDChatPhoto *photo in result.photos) {
				TDFile *big = photo.sizes.lastObject.photo;
				if (!big)
					continue;
				TDFile *small = photo.sizes.firstObject.photo;
				[photos addObject:@{
					@"photoId" : @(photo.identifier),
					@"date" : @(photo.addedDate),
					@"fileId" : @(big.identifier),
					@"smallFileId" : @((small ? small : big).identifier),
				}];
			}
			completion(photos, result.totalCount, nil);
		}];
}

- (void)setPersonalPhotoAtPath:(NSString *)path
					   forUser:(int64_t)userId
					   suggest:(BOOL)suggest
					completion:(void (^)(TDError *))completion {
	if (!path.length) {
		if (completion)
			completion(TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	TDInputChatPhotoStatic *photo = [[TDInputChatPhotoStatic alloc] initWithPhoto:[[TDInputFileLocal alloc] initWithPath:path]];
	TDFunction *function = nil;
	if (suggest)
		function = [[TDSuggestUserProfilePhoto alloc] initWithUserId:userId photo:photo];
	else
		function = [[TDSetUserPersonalProfilePhoto alloc] initWithUserId:userId photo:photo];
	[self tg_ok:function completion:completion];
}

- (void)removePersonalPhotoForUser:(int64_t)userId completion:(void (^)(TDError *))completion {
	[self tg_ok:[[TDSetUserPersonalProfilePhoto alloc] initWithUserId:userId photo:nil] completion:completion];
}

#pragma mark - birthdays

- (void)setMyBirthdateDay:(NSInteger)day
					month:(NSInteger)month
					 year:(NSInteger)year
			   completion:(void (^)(TDError *))completion {
	TDBirthdate *birthdate = nil;
	if (day > 0 && month > 0)
		birthdate = [[TDBirthdate alloc] initWithDay:(int32_t)day month:(int32_t)month year:(int32_t)year];
	[self tg_ok:[[TDSetBirthdate alloc] initWithBirthdate:birthdate] completion:completion];
}

- (void)suggestBirthdateToUser:(int64_t)userId
						   day:(NSInteger)day
						 month:(NSInteger)month
						  year:(NSInteger)year
					completion:(void (^)(TDError *))completion {
	if (day < 1 || month < 1) {
		if (completion)
			completion(TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self tg_ok:[[TDSuggestUserBirthdate alloc] initWithUserId:userId
													 birthdate:[[TDBirthdate alloc] initWithDay:(int32_t)day
																						 month:(int32_t)month
																						  year:(int32_t)year]]
		completion:completion];
}

- (void)birthdateForUser:(int64_t)userId
			  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self tg_userFull:userId completion:^(TDUserFullInfo *full, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(TGBirthdateInfo(full.rawJSON[@"birthdate"]), nil);
	}];
}

- (void)hideContactCloseBirthdays {
	[self sendFunction:[[TDHideContactCloseBirthdays alloc] init] typedCompletion:nil];
	self.closeBirthdayUsers = @[];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGCloseBirthdaysDidChangeNotification
					  object:nil];
}

- (void)handleUpdateContactCloseBirthdays:(NSDictionary *)update {
	NSArray *raw = TGArray(update[@"close_birthday_users"]);
	NSMutableArray *users = [NSMutableArray arrayWithCapacity:raw.count];
	for (id entry in raw) {
		NSDictionary *dict = TGDict(entry);
		int64_t userId = [dict[@"user_id"] longLongValue];
		if (!userId)
			continue;
		NSDictionary *birthdate = TGBirthdateInfo(dict[@"birthdate"]);
		[users addObject:birthdate
			? @{@"userId" : @(userId), @"birthdate" : birthdate}
			: @{@"userId" : @(userId)}];
	}
	self.closeBirthdayUsers = users;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGCloseBirthdaysDidChangeNotification
					  object:nil];
}

#pragma mark - profile extras

- (void)noteForUser:(int64_t)userId completion:(void (^)(NSString *, TDError *))completion {
	[self tg_userFull:userId completion:^(TDUserFullInfo *full, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(full.note.text, nil);
	}];
}

- (void)setNote:(NSString *)note forUser:(int64_t)userId completion:(void (^)(TDError *))completion {
	[self tg_ok:[[TDSetUserNote alloc] initWithUserId:userId
												 note:[[TDFormattedText alloc] initWithText:note entities:@[]]]
		completion:completion];
}

- (void)groupsInCommonWithUser:(int64_t)userId
					completion:(void (^)(NSArray *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetGroupsInCommon alloc] initWithUserId:userId offsetChatId:0 limit:100]
		typedCompletion:^(TDChats *result, TDError *error) {
			if (error != nil) {
				if (completion)
					completion(nil, error);
				return;
			}
			[weakSelf tg_fetchChats:result.chatIds completion:completion];
		}];
}

- (void)suitablePersonalChatsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetSuitablePersonalChats alloc] init]
		typedCompletion:^(TDChats *result, TDError *error) {
			if (error != nil) {
				if (completion)
					completion(nil, error);
				return;
			}
			[weakSelf tg_fetchChats:result.chatIds completion:completion];
		}];
}

- (void)personalChatForUser:(int64_t)userId completion:(void (^)(int64_t, TDError *))completion {
	[self tg_userFull:userId completion:^(TDUserFullInfo *full, TDError *error) {
		if (completion)
			completion(error == nil ? full.personalChatId : 0, error);
	}];
}

- (void)giftEligibilityForUser:(int64_t)userId
					 completion:(void (^)(BOOL, BOOL, TDError *))completion {
	[self tg_userFull:userId completion:^(TDUserFullInfo *full, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(NO, NO, error);
			return;
		}
		TDAcceptedGiftTypes *accepted = full.giftSettings.acceptedGiftTypes;
		if (!accepted) {
			completion(YES, YES, nil);
			return;
		}
		completion(TGContactAcceptsGifts(accepted), TGContactAcceptsPremiumGift(accepted), nil);
	}];
}

#pragma mark - support

- (void)isUserBlocked:(int64_t)userId completion:(void (^)(BOOL, TDError *))completion {
	[self tg_userFull:userId completion:^(TDUserFullInfo *full, TDError *error) {
		if (completion)
			completion(error == nil ? TGContactIsBlocked(full.blockList) : NO, error);
	}];
}

#pragma mark - moved from TGClient.m core

- (NSDictionary *)contactRowFromUser:(NSDictionary *)u {
	NSDictionary *status = TGUserStatusInfo(u[@"status"]);
	NSDictionary *photo = TGDict(TGDict(u[@"profile_photo"])[@"small"]);
	return @{
		@"id" : u[@"id"] ?: @(0),
		@"first_name" : u[@"first_name"] ?: @"",
		@"last_name" : u[@"last_name"] ?: @"",
		@"phone" : u[@"phone_number"] ?: @"",
		@"username" : TGActiveUsername(u) ?: @"",
		@"photoFileId" : photo[@"id"] ?: [NSNull null],
		@"photoUniqueId" : TGDict(photo[@"remote"])[@"unique_id"] ?: [NSNull null],
		@"isOnline" : status[@"isOnline"],
		@"statusText" : status[@"text"],
		@"statusRank" : status[@"rank"],
	};
}

- (void)deliverContacts:(NSArray *)users error:(TDError *)error {
	if (self.contactsFetchStartedAt > 0) {
		NSLog(@"PERF contacts %lu rows to %lu callers in %.0f ms",
			(unsigned long)users.count, (unsigned long)self.contactWaiters.count,
			([NSDate timeIntervalSinceReferenceDate] - self.contactsFetchStartedAt) * 1000.0);
		self.contactsFetchStartedAt = 0;
	}
	self.contactsFetchInFlight = NO;
	self.contactsFetchIssuedAt = 0;
	NSArray *waiting = [self.contactWaiters copy];
	[self.contactWaiters removeAllObjects];
	for (void (^waiter)(NSArray *, TDError *) in waiting)
		waiter(users, error);
}

- (void)contactsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	if (completion)
		[self.contactWaiters addObject:[completion copy]];
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (self.contactsFetchInFlight && now - self.contactsFetchIssuedAt < kContactsFetchRetryAfter)
		return;
	self.contactsFetchInFlight = YES;
	self.contactsFetchIssuedAt = now;
	self.contactsFetchStartedAt = TGPerfLogging()
		? [NSDate timeIntervalSinceReferenceDate]
		: 0;

	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetContacts alloc] init] typedCompletion:^(TDUsers *result, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf deliverContacts:nil error:error];
			return;
		}
		NSArray *ids = result.userIds;
		if (!ids.count) {
			[strongSelf deliverContacts:@[] error:nil];
			return;
		}

		NSTimeInterval startedAt = TGPerfLogging()
			? [NSDate timeIntervalSinceReferenceDate]
			: 0;
		NSMutableArray *users = [NSMutableArray arrayWithCapacity:ids.count];
		NSMutableArray *missing = [NSMutableArray array];
		for (NSNumber *uid in ids) {
			NSDictionary *known = strongSelf.userRecordsById[uid];
			if (known)
				[users addObject:[strongSelf contactRowFromUser:known]];
			else
				[missing addObject:uid];
		}
		if (startedAt > 0)
			NSLog(@"PERF contacts %lu cached, %lu to fetch, built in %.0f ms",
				(unsigned long)users.count, (unsigned long)missing.count,
				([NSDate timeIntervalSinceReferenceDate] - startedAt) * 1000.0);

		if (!missing.count) {
			[strongSelf deliverContacts:users error:nil];
			return;
		}

		__block NSUInteger left = missing.count;
		__block TDError *firstError = nil;
		for (NSNumber *uid in missing) {
			[strongSelf sendFunction:[[TDGetUser alloc] initWithUserId:uid.longLongValue]
				typedCompletion:^(TDUser *user, TDError *userError) {
					TGClient *innerSelf = weakSelf;
					if (userError != nil) {
						if (!firstError)
							firstError = userError;
					} else {
						NSDictionary *wire = user.rawJSON;
						[innerSelf capUserRegistriesIfNeeded];
						innerSelf.userRecordsById[@(user.identifier)] = wire;
						[innerSelf cacheProfilePhoto:wire];
						[users addObject:[innerSelf contactRowFromUser:wire]];
					}
					if (--left == 0 && innerSelf) {
						if (firstError)
							[innerSelf deliverContacts:nil error:firstError];
						else
							[innerSelf deliverContacts:users error:nil];
					}
				}];
		}
	}];
}

- (void)privateChatWithUser:(int64_t)userId completion:(void (^)(int64_t, TDError *))completion {
	[self sendFunction:[[TDCreatePrivateChat alloc] initWithUserId:userId force:NO]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (completion)
				completion(error == nil ? chat.identifier : 0, error);
		}];
}

- (void)canSendMessageToUser:(int64_t)userId
				  completion:(void (^)(BOOL, BOOL, NSInteger, NSString *, TDError *))completion {
	if (userId == 0) {
		if (completion)
			completion(NO, NO, 0, @"deleted", nil);
		return;
	}
	[self sendFunction:[[TDCanSendMessageToUser alloc] initWithUserId:userId onlyLocal:NO]
		typedCompletion:^(TDCanSendMessageToUserResult *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(NO, NO, 0, nil, error);
				return;
			}
			TDCanSendMessageToUserResultKind kind = result.kind;
			BOOL isPaid = kind == TDCanSendMessageToUserResultKindCanSendMessageToUserResultUserHasPaidMessages;
			NSInteger starCount = isPaid
				? (NSInteger)((TDCanSendMessageToUserResultUserHasPaidMessages *)result).outgoingPaidMessageStarCount
				: 0;
			NSString *blockReason = TGContactCanSendBlockReason(kind);
			completion(blockReason == nil, isPaid, starCount, blockReason, nil);
		}];
}

- (void)userForPhone:(NSString *)phone completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!phone.length) {
		if (completion)
			completion(nil, TGContactsFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDSearchUserByPhoneNumber alloc] initWithPhoneNumber:phone onlyLocal:NO]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSMutableDictionary *row = [@{
				@"id" : @(user.identifier),
				@"first_name" : user.firstName,
				@"last_name" : user.lastName,
				@"phone" : user.phoneNumber,
			} mutableCopy];
			NSString *username = TGActiveUsername(user.rawJSON);
			if (username)
				row[@"username"] = username;
			completion(row, nil);
		}];
}

@end
