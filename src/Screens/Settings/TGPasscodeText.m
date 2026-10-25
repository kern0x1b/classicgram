#import "TGPasscodeText.h"
#import "TGLocalization.h"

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
		return TGL(@"Passcode.AutoLockImmediately", @"Immediately");
	if (seconds == 60)
		return TGL(@"PasscodeSettings.AutoLock.IfAwayFor_1minute", @"If away for 1 min");
	if (seconds == 5 * 60)
		return TGL(@"PasscodeSettings.AutoLock.IfAwayFor_5minutes", @"If away for 5 min");
	if (seconds == 60 * 60)
		return TGL(@"PasscodeSettings.AutoLock.IfAwayFor_1hour", @"If away for 1 hour");
	if (seconds == 5 * 60 * 60)
		return TGL(@"PasscodeSettings.AutoLock.IfAwayFor_5hours", @"If away for 5 hours");
	if (seconds < 60 * 60)
		return [NSString stringWithFormat:TGL(@"Passcode.AutoLockInMinutesFormat", @"in %d minutes"), (int)(seconds / 60)];
	return [NSString stringWithFormat:TGL(@"Passcode.AutoLockInHoursFormat", @"in %d hours"), (int)(seconds / 3600)];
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
		return TGL(@"Passcode.ASimplePasscodeIsExactlyFourDigits", @"A simple passcode is exactly four digits.");
	if (!simple && text.length < 4)
		return TGL(@"Passcode.PleaseEnterAtLeastFourCharacters", @"Please enter at least four characters.");
	return nil;
}
