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
		case TDAuthenticationCodeTypeKindUnknown:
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
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseAndroid:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseIos:
		case TDAuthenticationCodeTypeKindUnknown:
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
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall:
		case TDAuthenticationCodeTypeKindUnknown:
			return 0;
	}
}

TDUsernames *TGAccountUsernamesWithLists(TDUsernames *usernames, NSArray<NSString *> *active, NSArray<NSString *> *disabled) {
	return [[TDUsernames alloc] initWithActiveUsernames:active disabledUsernames:disabled editableUsername:usernames.editableUsername ?: @"" collectibleUsernames:usernames.collectibleUsernames ?: @[] secondaryUsername:usernames.secondaryUsername ?: @""];
}

NSArray<TDReceivedGift *> *TGAccountGiftsPinnedFirst(TDReceivedGifts *gifts) {
	NSMutableArray<TDReceivedGift *> *pinned = [NSMutableArray array];
	NSMutableArray<TDReceivedGift *> *others = [NSMutableArray array];
	for (TDReceivedGift *received in gifts.gifts) {
		if (received.isPinned)
			[pinned addObject:received];
		else
			[others addObject:received];
	}
	[pinned addObjectsFromArray:others];
	return pinned;
}
