#import "TGFlattenAccount.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import "TDAuthenticationCodeType.h"

static NSDictionary *TGFADict(id value) {
	if (![value isKindOfClass:[NSDictionary class]])
		return nil;
	return value;
}

static NSString *TGFAString(id value) {
	if (![value isKindOfClass:[NSString class]])
		return @"";
	return value;
}

static NSNumber *TGFANumber(id value) {
	if (![value isKindOfClass:[NSNumber class]])
		return @0;
	return value;
}

static NSNumber *TGFABool(id value) {
	if (![value isKindOfClass:[NSNumber class]])
		return @NO;
	return TGFlattenBool(value) ? @YES : @NO;
}

NSString *TGAccountCodeDescription(NSDictionary *type, NSString *phone) {
	NSString *name = TGFAString(TGFlattenDictOf(type)[@"@type"]);
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeTelegramMessage)
		return TGStr_Login_EnterCodeTelegramText(TGFlattenLength(phone) ? phone : TGStr_Login_Account_YourPhone());
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseAndroid ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseIos)
		return TGStr_Login_EnterCodeSMSText(TGFlattenLength(phone) ? phone : TGStr_Login_Account_YourPhone());
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall)
		return TGStr_Login_CodeSentCall();
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall)
		return TGStr_Login_CodePhonePatternInfoText();
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall)
		return TGStr_Login_Account_FlashCallNotice();
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment)
		return TGStr_Login_EnterCodeFragmentText(TGFlattenLength(phone) ? phone : TGStr_Login_Account_YourPhone());
	if (TGFlattenLength(name))
		return TGStr_Login_Account_EnterCodeReceived();
	return @"";
}

NSString *TGAccountNextTitle(NSDictionary *type) {
	NSString *name = TGFAString(TGFlattenDictOf(type)[@"@type"]);
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall)
		return TGStr_Login_SendCodeViaCall();
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase)
		return TGStr_Login_SendCodeViaSms();
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment)
		return TGStr_Login_GetCodeViaFragment();
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeTelegramMessage)
		return TGStr_Login_Account_SendCodeViaTelegram();
	if (TGFlattenLength(name))
		return TGStr_Login_Account_SendCodeAgain();
	return @"";
}

static NSInteger TGAccountCodeLength(NSDictionary *type) {
	NSDictionary *safe = TGFADict(type);
	if (!safe)
		return 0;
	return TGFlattenInteger(TGFANumber(TGFlattenDictOf(safe)[@"length"]));
}

NSDictionary *TGAccountCodeInfoDict(NSDictionary *codeInfo) {
	NSDictionary *info = TGFADict(codeInfo);
	if (!info)
		return nil;
	NSString *phone = TGFAString(TGFlattenDictOf(info)[@"phone_number"]);
	NSDictionary *type = TGFADict(TGFlattenDictOf(info)[@"type"]);
	NSDictionary *next = TGFADict(TGFlattenDictOf(info)[@"next_type"]);
	return @{
		@"phone" : phone,
		@"type" : TGFAString(TGFlattenDictOf(type)[@"@type"]),
		@"description" : TGAccountCodeDescription(type, phone),
		@"length" : @(TGAccountCodeLength(type)),
		@"timeout" : TGFANumber(TGFlattenDictOf(info)[@"timeout"]),
		@"nextType" : TGFAString(TGFlattenDictOf(next)[@"@type"]),
		@"nextDescription" : TGAccountNextTitle(next),
	};
}

NSDictionary *TGAccountEmailCodeInfo(NSDictionary *codeInfo) {
	NSDictionary *info = TGFADict(codeInfo);
	if (!info)
		return nil;
	return @{
		@"pattern" : TGFAString(TGFlattenDictOf(info)[@"email_address_pattern"]),
		@"codeLength" : TGFANumber(TGFlattenDictOf(info)[@"length"]),
	};
}

NSDictionary *TGAccountSessionDict(NSDictionary *session) {
	NSDictionary *safe = TGFADict(session);
	if (!safe)
		return nil;
	return @{
		@"id" : TGFlattenDictOf(safe)[@"id"] ?: @0,
		@"appName" : TGFAString(TGFlattenDictOf(safe)[@"application_name"]),
		@"deviceModel" : TGFAString(TGFlattenDictOf(safe)[@"device_model"]),
		@"platform" : [NSString stringWithFormat:@"%@ %@",
			TGFAString(TGFlattenDictOf(safe)[@"platform"]),
			TGFAString(TGFlattenDictOf(safe)[@"system_version"])],
		@"ip" : TGFAString(TGFlattenDictOf(safe)[@"ip_address"]),
		@"location" : TGFAString(TGFlattenDictOf(safe)[@"location"]),
		@"isPasswordPending" : TGFABool(TGFlattenDictOf(safe)[@"is_password_pending"]),
		@"isUnconfirmed" : TGFABool(TGFlattenDictOf(safe)[@"is_unconfirmed"]),
	};
}
