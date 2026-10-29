#import "TGAccountDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import "TDLib.h"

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

TDUsernames *TGAccountUsernamesWithLists(TDUsernames *usernames, NSArray<NSString *> *active, NSArray<NSString *> *disabled) {
	return [TDUsernames objectWithJSON:@{
		@"@type" : @"usernames",
		@"active_usernames" : active,
		@"disabled_usernames" : disabled,
		@"editable_username" : usernames.editableUsername ?: @"",
		@"collectible_usernames" : usernames.collectibleUsernames ?: @[],
	}];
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
