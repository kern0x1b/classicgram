#import "TGFlattenAccount.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import "TDAuthenticationCodeType.h"
#import "TDAuthenticationCodeTypeCall.h"
#import "TDAuthenticationCodeTypeFirebaseAndroid.h"
#import "TDAuthenticationCodeTypeFirebaseIos.h"
#import "TDAuthenticationCodeTypeFragment.h"
#import "TDAuthenticationCodeTypeMissedCall.h"
#import "TDAuthenticationCodeTypeSms.h"
#import "TDAuthenticationCodeTypeTelegramMessage.h"
#import "TDAudio.h"
#import "TDAudios.h"
#import "TDBirthdate.h"
#import "TDChatPhoto.h"
#import "TDChatPhotos.h"
#import "TDFile.h"
#import "TDFormattedText.h"
#import "TDGift.h"
#import "TDPhotoSize.h"
#import "TDProfilePhoto.h"
#import "TDReceivedGift.h"
#import "TDReceivedGifts.h"
#import "TDSentGift.h"
#import "TDSentGiftRegular.h"
#import "TDSentGiftUpgraded.h"
#import "TDUpgradedGift.h"
#import "TDUser.h"
#import "TDUserFullInfo.h"
#import "TDUsernames.h"
#import "TDVerificationStatus.h"

NSString *TGAccountCodeDescription(TDAuthenticationCodeType *type, NSString *phone) {
	switch (type.kind) {
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeTelegramMessage:
			return TGStr_Login_EnterCodeTelegramText(TGFlattenLength(phone) ? phone : TGStr_Login_Account_YourPhone());
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseAndroid:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseIos:
			return TGStr_Login_EnterCodeSMSText(TGFlattenLength(phone) ? phone : TGStr_Login_Account_YourPhone());
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall:
			return TGStr_Login_CodeSentCall();
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall:
			return TGStr_Login_CodePhonePatternInfoText();
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall:
			return TGStr_Login_Account_FlashCallNotice();
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment:
			return TGStr_Login_EnterCodeFragmentText(TGFlattenLength(phone) ? phone : TGStr_Login_Account_YourPhone());
		default:
			return type ? TGStr_Login_Account_EnterCodeReceived() : @"";
	}
}

NSString *TGAccountNextTitle(TDAuthenticationCodeType *type) {
	switch (type.kind) {
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall:
			return TGStr_Login_SendCodeViaCall();
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase:
			return TGStr_Login_SendCodeViaSms();
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment:
			return TGStr_Login_GetCodeViaFragment();
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeTelegramMessage:
			return TGStr_Login_Account_SendCodeViaTelegram();
		default:
			return type ? TGStr_Login_Account_SendCodeAgain() : @"";
	}
}

NSInteger TGAccountCodeLength(TDAuthenticationCodeType *type) {
	switch (type.kind) {
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall:
			return ((TDAuthenticationCodeTypeCall *)type).length;
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseAndroid:
			return ((TDAuthenticationCodeTypeFirebaseAndroid *)type).length;
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseIos:
			return ((TDAuthenticationCodeTypeFirebaseIos *)type).length;
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment:
			return ((TDAuthenticationCodeTypeFragment *)type).length;
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall:
			return ((TDAuthenticationCodeTypeMissedCall *)type).length;
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms:
			return ((TDAuthenticationCodeTypeSms *)type).length;
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeTelegramMessage:
			return ((TDAuthenticationCodeTypeTelegramMessage *)type).length;
		default:
			return 0;
	}
}

NSDictionary *TGAccountUserRow(TDUser *user) {
	if (!user)
		return nil;
	NSString *first = user.firstName ?: @"";
	NSString *last = user.lastName ?: @"";
	NSString *name = last.length ? [NSString stringWithFormat:@"%@ %@", first, last] : first;
	TDProfilePhoto *photo = user.profilePhoto;
	return @{
		@"id" : @(user.identifier),
		@"firstName" : first,
		@"lastName" : last,
		@"name" : name,
		@"username" : user.usernames.editableUsername ?: @"",
		@"phoneNumber" : user.phoneNumber ?: @"",
		@"isPremium" : @(user.isPremium),
		@"isVerified" : @(user.verificationStatus.isVerified),
		@"smallFileId" : @(photo.small.identifier),
		@"bigFileId" : @(photo.big.identifier),
	};
}

NSDictionary *TGAccountProfileRow(TDUser *user, TDUserFullInfo *fullInfo) {
	NSDictionary *base = TGAccountUserRow(user);
	if (!base)
		return nil;
	NSMutableDictionary *row = [NSMutableDictionary dictionaryWithDictionary:base];
	TDBirthdate *birthdate = fullInfo.birthdate;
	row[@"bio"] = fullInfo.bio.text ?: @"";
	row[@"birthdayDay"] = @(birthdate.day);
	row[@"birthdayMonth"] = @(birthdate.month);
	row[@"birthdayYear"] = @(birthdate.year);
	row[@"personalChatId"] = @(fullInfo.personalChatId);
	return row;
}

NSDictionary *TGAccountUsernamesRow(TDUsernames *usernames) {
	return @{
		@"editable" : usernames.editableUsername ?: @"",
		@"active" : usernames.activeUsernames ?: @[],
		@"disabled" : usernames.disabledUsernames ?: @[],
	};
}

NSArray *TGAccountProfilePhotoRows(TDChatPhotos *photos) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDChatPhoto *photo in photos.photos) {
		NSNumber *small = nil;
		NSNumber *big = nil;
		NSInteger bestWidth = -1;
		NSInteger smallestWidth = NSIntegerMax;
		for (TDPhotoSize *size in photo.sizes) {
			TDFile *file = size.photo;
			if (!file)
				continue;
			if (size.width > bestWidth) {
				bestWidth = size.width;
				big = @(file.identifier);
			}
			if (size.width < smallestWidth) {
				smallestWidth = size.width;
				small = @(file.identifier);
			}
		}
		[out addObject:@{
			@"id" : @(photo.identifier),
			@"fileId" : big ?: @0,
			@"smallFileId" : small ?: @0,
			@"date" : @(photo.addedDate),
		}];
	}
	return out;
}

NSArray *TGAccountProfileAudioRows(TDAudios *audios) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDAudio *audio in audios.audios) {
		[out addObject:@{
			@"fileId" : @(audio.audio.identifier),
			@"title" : audio.title ?: @"",
			@"performer" : audio.performer ?: @"",
			@"duration" : @(audio.duration),
		}];
	}
	return out;
}

NSArray *TGAccountGiftRows(TDReceivedGifts *gifts) {
	NSMutableArray *pinnedRows = [NSMutableArray array];
	NSMutableArray *otherRows = [NSMutableArray array];
	for (TDReceivedGift *received in gifts.gifts) {
		TDSentGift *sent = received.gift;
		BOOL isUnique = sent.kind == TDSentGiftKindSentGiftUpgraded;
		NSMutableDictionary *row = [NSMutableDictionary dictionaryWithDictionary:@{
			@"giftId" : received.receivedGiftId ?: @"",
			@"title" : TGStr_GiftLink_Gift(),
			@"isUnique" : @(isUnique),
			@"isSaved" : @(received.isSaved),
			@"isPinned" : @(received.isPinned),
		}];
		if (isUnique) {
			TDUpgradedGift *upgraded = ((TDSentGiftUpgraded *)sent).gift;
			row[@"title"] = upgraded.title ?: TGStr_GiftLink_Gift();
			row[@"starCount"] = @0;
			row[@"valueCurrency"] = upgraded.valueCurrency ?: @"";
			row[@"valueAmount"] = @(upgraded.valueAmount);
		} else {
			row[@"starCount"] = @(((TDSentGiftRegular *)sent).gift.starCount);
		}
		if (received.isPinned)
			[pinnedRows addObject:row];
		else
			[otherRows addObject:row];
	}
	[pinnedRows addObjectsFromArray:otherRows];
	return pinnedRows;
}
