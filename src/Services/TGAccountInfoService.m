#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGInternalLinkUsername.h"
#import "TGWebLinkService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGAccountInfoService.h"

static TDError *TGAccountInfoFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

@implementation TGAccountInfoService

+ (void)accountWithPhoneDetailsWithCompletion:(void (^)(TDUser *_Nullable user, TDPhoneNumberInfo *_Nullable phoneInfo, TDError *_Nullable error))completion {
	[[TGClient shared] accountInfoWithCompletion:^(TDUser *user, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		if (user == nil) {
			completion(nil, nil, TGAccountInfoFailure(@"missingAccount"));
			return;
		}
		if (user.phoneNumber.length == 0) {
			completion(user, nil, nil);
			return;
		}
		[self phoneNumberInfoWithPhoneNumberPrefix:user.phoneNumber completion:^(TDPhoneNumberInfo *phoneInfo, TDError *phoneError) {
			if (phoneError != nil) {
				completion(user, nil, phoneError);
				return;
			}
			if (phoneInfo.formattedPhoneNumber.length == 0) {
				completion(user, nil, TGAccountInfoFailure(@"missingFormattedPhoneNumber"));
				return;
			}
			completion(user, phoneInfo, nil);
		}];
	}];
}

+ (void)callingCodePrefillWithCompletion:(void (^)(NSString *_Nullable prefill, TDError *_Nullable error))completion {
	[self countryCodeWithCompletion:^(TDText *guessed, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSString *countryCode = guessed.text;
		if (countryCode.length == 0) {
			completion(@"+", nil);
			return;
		}
		[self countriesWithCompletion:^(TDCountries *known, TDError *countriesError) {
			if (countriesError != nil) {
				completion(nil, countriesError);
				return;
			}
			NSString *prefill = @"+";
			for (TDCountryInfo *country in known.countries) {
				if (![country.countryCode isEqualToString:countryCode])
					continue;
				NSArray<NSString *> *calling = country.callingCodes;
				if (calling.count)
					prefill = [NSString stringWithFormat:@"+%@", calling[0]];
				break;
			}
			completion(prefill, nil);
		}];
	}];
}

+ (void)bioForCurrentUserWithCompletion:(void (^)(TDFormattedText *_Nullable bio, TDError *_Nullable error))completion {
	NSDictionary *me = [TGClient shared].me;
	if (![me isKindOfClass:NSDictionary.class] || ![me[@"id"] isKindOfClass:NSNumber.class]) {
		completion(nil, TGAccountInfoFailure(@"missingAccount"));
		return;
	}
	[[TGClient shared] bioForUser:[me[@"id"] longLongValue] completion:completion];
}

+ (void)profileAudiosForCurrentUserWithOffset:(NSInteger)offset limit:(NSInteger)limit completion:(void (^)(TDAudios *_Nullable audios, TDError *_Nullable error))completion {
	[self currentUserWithCompletion:^(TDUser *user, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (user == nil) {
			completion(nil, TGAccountInfoFailure(@"missingAccount"));
			return;
		}
		[[TGClient shared] profileAudiosForUser:user.identifier offset:offset limit:limit completion:completion];
	}];
}

+ (void)publicLinkWithCompletion:(void (^)(NSString *_Nullable url, NSInteger expiresIn, TDError *_Nullable error))completion {
	[self userLinkWithRemoveMessagesFee:NO returnPermanentLink:NO revokePreviousLinks:NO completion:^(TDUserLink *link, TDError *error) {
		if (error != nil) {
			completion(nil, 0, error);
			return;
		}
		NSString *url = link.url;
		NSInteger expiresIn = link.expiresIn;
		NSString *username = TGUsernameInInternalPublicChatLink(url);
		if (username == nil) {
			completion(url, expiresIn, nil);
			return;
		}
		[TGWebLinkService publicLinkForUsername:username completion:^(NSString *_Nullable httpLink, TDError *_Nullable linkError) {
			if (linkError != nil) {
				completion(nil, 0, linkError);
				return;
			}
			if (httpLink.length == 0) {
				completion(nil, 0, TGAccountInfoFailure(@"PUBLIC_LINK_EMPTY"));
				return;
			}
			completion(httpLink, expiresIn, nil);
		}];
	}];
}

+ (void)emojiStatusStickerForCurrentUserWithCompletion:(void (^)(TDSticker *_Nullable sticker, TDError *_Nullable error))completion {
	[self currentUserWithCompletion:^(TDUser *user, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		int64_t myUserId = user.identifier;
		[TGContactsService emojiStatusForUser:myUserId completion:^(TDEmojiStatus *status, TDSticker *sticker, TDError *statusError) {
			if (statusError != nil) {
				completion(nil, statusError);
				return;
			}
			completion(sticker, nil);
		}];
	}];
}

+ (void)profileInfoWithPersonalChatTitleWithCompletion:(void (^)(TDUser *_Nullable user, TDUserFullInfo *_Nullable fullInfo, NSString *_Nullable personalChatTitle))completion {
	[self profileInfoWithCompletion:^(TDUser *user, TDUserFullInfo *fullInfo, TDError *error) {
		if (user == nil) {
			completion(nil, nil, nil);
			return;
		}
		int64_t personal = fullInfo.personalChatId;
		if (!personal) {
			completion(user, fullInfo, nil);
			return;
		}
		[TGChatService titleForChatId:personal completion:^(NSString *title, TDError *titleError) {
			completion(user, fullInfo, title);
		}];
	}];
}

@end
