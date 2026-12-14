#import "TDLib.h"
#import "TGClient.h"
#import "TDError.h"
#import "TGContactsService.h"
#import "TGClient+Contacts.h"
#import "TGClient+WebLinks.h"
#import "TGStickerCatalogService.h"
#import "TGStrings.h"
#import "TGUserStatusDerivation.h"

static TDError *TGContactsServiceFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

static void TGContactsServiceResolveStatus(TDEmojiStatus *status, void (^completion)(TDEmojiStatus *_Nullable, TDSticker *_Nullable, TDError *_Nullable)) {
	if (status == nil) {
		completion(nil, nil, nil);
		return;
	}
	int64_t customEmojiId = TGEmojiStatusCustomEmojiId(status);
	if (customEmojiId == 0) {
		completion(nil, nil, TGContactsServiceFailure());
		return;
	}
	[TGStickerCatalogService customEmojiStickerWithId:customEmojiId completion:^(TDSticker *sticker, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		if (sticker == nil) {
			completion(nil, nil, TGContactsServiceFailure());
			return;
		}
		completion(status, sticker, nil);
	}];
}

static void TGContactsServiceResolveVerification(TDBotVerification *verification, void (^completion)(TDBotVerification *_Nullable, TDSticker *_Nullable, TDError *_Nullable)) {
	if (verification == nil) {
		completion(nil, nil, nil);
		return;
	}
	int64_t iconCustomEmojiId = verification.iconCustomEmojiId;
	if (iconCustomEmojiId == 0) {
		completion(nil, nil, TGContactsServiceFailure());
		return;
	}
	[TGStickerCatalogService customEmojiStickerWithId:iconCustomEmojiId completion:^(TDSticker *sticker, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		if (sticker == nil) {
			completion(nil, nil, TGContactsServiceFailure());
			return;
		}
		completion(verification, sticker, nil);
	}];
}

@implementation TGContactsService

+ (void)emojiStatusForUser:(int64_t)userId completion:(void (^)(TDEmojiStatus *_Nullable, TDSticker *_Nullable, TDError *_Nullable))completion {
	[self userWithUserId:userId completion:^(TDUser *user, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		TGContactsServiceResolveStatus(user.emojiStatus, completion);
	}];
}

+ (void)emojiStatusForChat:(int64_t)chatId completion:(void (^)(TDEmojiStatus *_Nullable, TDSticker *_Nullable, TDError *_Nullable))completion {
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		TGContactsServiceResolveStatus(chat.emojiStatus, completion);
	}];
}

+ (void)botVerificationForUser:(int64_t)userId completion:(void (^)(TDBotVerification *_Nullable, TDSticker *_Nullable, TDError *_Nullable))completion {
	[self userFullInfoWithUserId:userId completion:^(TDUserFullInfo *full, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		TGContactsServiceResolveVerification(full.botVerification, completion);
	}];
}

+ (void)botVerificationForChat:(int64_t)chatId completion:(void (^)(TDBotVerification *_Nullable, TDSticker *_Nullable, TDError *_Nullable))completion {
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		TDChatType *type = chat.type;
		if (type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil, nil, nil);
			return;
		}
		[self supergroupFullInfoWithSupergroupId:((TDChatTypeSupergroup *)type).supergroupId completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
			if (fullError != nil) {
				completion(nil, nil, fullError);
				return;
			}
			TGContactsServiceResolveVerification(full.botVerification, completion);
		}];
	}];
}

+ (void)resolveContactQRCode:(NSString *)payload
			  completion:(void (^)(TDUser *user, BOOL recognizedCode, TDError *error))completion {
	if (!payload.length) {
		if (completion)
			completion(nil, NO, nil);
		return;
	}
	[[TGClient shared] resolveLink:payload completion:^(TDInternalLinkType *link, TDError *error) {
		if (link.kind == TDInternalLinkTypeKindInternalLinkTypeUserToken) {
			NSString *token = ((TDInternalLinkTypeUserToken *)link).token;
			if (!token.length) {
				if (completion)
					completion(nil, NO, nil);
				return;
			}
			[self userForToken:token completion:^(TDUser *user, TDError *error) {
				if (completion)
					completion(user, YES, error);
			}];
			return;
		}
		if (link.kind == TDInternalLinkTypeKindInternalLinkTypePublicChat) {
			NSString *username = ((TDInternalLinkTypePublicChat *)link).chatUsername;
			if (!username.length) {
				if (completion)
					completion(nil, NO, nil);
				return;
			}
			[self userForUsername:username completion:^(TDUser *user, TDError *error) {
				if (completion)
					completion(user, YES, error);
			}];
			return;
		}
		if (completion)
			completion(nil, NO, nil);
	}];
}

+ (void)userForToken:(NSString *)token completion:(void (^)(TDUser *_Nullable user, TDError *_Nullable error))completion {
	if (!token.length) {
		if (completion)
			completion(nil, TGContactsServiceFailure());
		return;
	}
	[self searchUserByTokenWithToken:token completion:^(TDUser *user, TDError *error) {
		if (completion)
			completion(error == nil ? user : nil, error);
	}];
}

+ (void)userIdForUsername:(NSString *)username completion:(void (^)(int64_t userId, TDError *_Nullable error))completion {
	NSString *name = username;
	while ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (!name.length) {
		if (completion)
			completion(0, TGContactsServiceFailure());
		return;
	}
	[self searchPublicChatWithUsername:name completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(0, error);
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypePrivate) {
			completion(0, TGContactsServiceFailure());
			return;
		}
		completion(((TDChatTypePrivate *)chat.type).userId, nil);
	}];
}

+ (void)userForUsername:(NSString *)username completion:(void (^)(TDUser *_Nullable user, TDError *_Nullable error))completion {
	[self userIdForUsername:username completion:^(int64_t userId, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(nil, error);
			return;
		}
		[self userWithUserId:userId completion:^(TDUser *user, TDError *userError) {
			if (completion)
				completion(userError == nil ? user : nil, userError);
		}];
	}];
}

+ (void)noteAndCommonGroupsForUser:(int64_t)userId
					noteCompletion:(void (^)(NSString *note, TDError *error))noteCompletion
			 commonGroupsCompletion:(void (^)(NSArray *chats, TDError *error))commonGroupsCompletion {
	[self noteForUser:userId completion:noteCompletion];
	[self groupsInCommonWithUser:userId completion:commonGroupsCompletion];
}

@end