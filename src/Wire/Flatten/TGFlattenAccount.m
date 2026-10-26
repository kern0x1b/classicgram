#import "TGFlattenAccount.h"
#import "TGLocalization.h"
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
		return [NSString stringWithFormat:TGL(@"Login.EnterCodeTelegramText", @"We've sent the code to the Telegram app for %@ on your other device."),
			TGFlattenLength(phone) ? phone : TGL(@"Login.Account.YourPhone", @"your phone")];
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseAndroid ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseIos)
		return [NSString stringWithFormat:TGL(@"Login.EnterCodeSMSText", @"We've sent an SMS with an activation code to your phone %@."),
			TGFlattenLength(phone) ? phone : TGL(@"Login.Account.YourPhone", @"your phone")];
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall)
		return TGL(@"Login.CodeSentCall", @"We are calling your phone to dictate a code.");
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall)
		return TGL(@"Login.CodePhonePatternInfoText", @"Please enter the last digits\nof the number that called.");
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall)
		return TGL(@"Login.Account.FlashCallNotice", @"We are calling your phone. Do not answer.");
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment)
		return [NSString stringWithFormat:TGL(@"Login.EnterCodeFragmentText", @"Get the code for %@ in the Anonymous Numbers section on Fragment."),
			TGFlattenLength(phone) ? phone : TGL(@"Login.Account.YourPhone", @"your phone")];
	if (TGFlattenLength(name))
		return TGL(@"Login.Account.EnterCodeReceived", @"Enter the code you received.");
	return @"";
}

NSString *TGAccountNextTitle(NSDictionary *type) {
	NSString *name = TGFAString(TGFlattenDictOf(type)[@"@type"]);
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall)
		return TGL(@"Login.SendCodeViaCall", @"Call me to dictate the code");
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord ||
		TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase)
		return TGL(@"Login.SendCodeViaSms", @"Send the code as an SMS");
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment)
		return TGL(@"Login.GetCodeViaFragment", @"Get a code via Fragment");
	if (TDAuthenticationCodeTypeKindForTypeName(name) == TDAuthenticationCodeTypeKindAuthenticationCodeTypeTelegramMessage)
		return TGL(@"Login.Account.SendCodeViaTelegram", @"Send code via Telegram");
	if (TGFlattenLength(name))
		return TGL(@"Login.Account.SendCodeAgain", @"Send code again");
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
