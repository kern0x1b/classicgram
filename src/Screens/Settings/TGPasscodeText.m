#import "TGPasscodeText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSArray *TGPasscodeAutoLockOptions(void) {
	return [NSArray arrayWithObjects:
			[NSNumber numberWithInteger:0],
		[NSNumber numberWithInteger:60],
		[NSNumber numberWithInteger:5 * 60],
		[NSNumber numberWithInteger:60 * 60],
		[NSNumber numberWithInteger:5 * 60 * 60], nil];
}

NSString *TGPasscodeAutoLockTitle(NSInteger seconds) {
	if (seconds <= 0)
		return TGStr_Passcode_AutoLockImmediately();
	if (seconds == 60)
		return TGStr_PasscodeSettings_AutoLock_IfAwayFor_1minute();
	if (seconds == 5 * 60)
		return TGStr_PasscodeSettings_AutoLock_IfAwayFor_5minutes();
	if (seconds == 60 * 60)
		return TGStr_PasscodeSettings_AutoLock_IfAwayFor_1hour();
	if (seconds == 5 * 60 * 60)
		return TGStr_PasscodeSettings_AutoLock_IfAwayFor_5hours();
	if (seconds < 60 * 60)
		return TGStr_Passcode_AutoLockInMinutesFormat((int)(seconds / 60));
	return TGStr_Passcode_AutoLockInHoursFormat((int)(seconds / 3600));
}

NSString *TGPasscodeAutoLockPickerTitle(NSInteger seconds, NSInteger current) {
	NSString *title = TGPasscodeAutoLockTitle(seconds);
	if (seconds == current)
		title = [title stringByAppendingString:@" ✓"];
	return title;
}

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
