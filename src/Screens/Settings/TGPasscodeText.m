#import "TGPasscodeText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

BOOL TGPasscodeTextIsDigits(NSString *text) {
	NSCharacterSet *notDigits = [[NSCharacterSet decimalDigitCharacterSet] invertedSet];
	return [text rangeOfCharacterFromSet:notDigits].location == NSNotFound;
}

NSString *TGPasscodeSetupRefusal(NSString *text, BOOL simple) {
	if (simple && (text.length != 4 || !TGPasscodeTextIsDigits(text)))
		return TGStr_Passcode_ASimplePasscodeIsExactlyFourDigits();
	if (!simple && text.length < 4)
		return TGStr_Passcode_PleaseEnterAtLeastFourCharacters();
	return nil;
}
