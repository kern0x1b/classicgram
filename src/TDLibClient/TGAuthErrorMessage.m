#import "TGAuthErrorMessage.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGAuthErrorMessage(NSString *rawMessage) {
	NSString *raw = [rawMessage isKindOfClass:[NSString class]] ? rawMessage : @"";
	NSString *code = [[raw stringByTrimmingCharactersInSet:
		[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];

	if ([code isEqualToString:@"PHONE_CODE_INVALID"] || [code isEqualToString:@"PHONE_CODE_EMPTY"] ||
		[code isEqualToString:@"CODE_INVALID"])
		return TGStr_Login_InvalidCodeError();
	if ([code isEqualToString:@"PHONE_CODE_EXPIRED"])
		return TGStr_Login_CodeExpiredError();
	if ([code isEqualToString:@"PHONE_NUMBER_INVALID"])
		return TGStr_Login_InvalidPhoneError();
	if ([code isEqualToString:@"PHONE_NUMBER_BANNED"] || [code isEqualToString:@"USER_DEACTIVATED_BAN"])
		return TGStr_Login_PhoneBannedError();
	if ([code isEqualToString:@"PASSWORD_HASH_INVALID"] || [code isEqualToString:@"PASSWORD_INVALID"])
		return TGStr_TwoStepAuth_ThatPasswordIsWrong();
	if ([code isEqualToString:@"PHONE_NUMBER_OCCUPIED"])
		return TGStr_Login_PhoneNumberOccupiedError();
	if ([code isEqualToString:@"FIRSTNAME_INVALID"] || [code isEqualToString:@"LASTNAME_INVALID"])
		return TGStr_Login_InvalidNameError();

	return TGStr_Login_UnknownError();
}
