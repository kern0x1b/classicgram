#import "TGLoginSession.h"

const NSInteger TGLoginDefaultCodeLength = 5;

@implementation TGLoginSession

+ (TGLoginCodeKind)codeKindForWord:(BOOL)isWord phrase:(BOOL)isPhrase {
	if (isPhrase)
		return TGLoginCodeKindPhrase;
	if (isWord)
		return TGLoginCodeKindWord;
	return TGLoginCodeKindNumeric;
}

+ (NSDictionary<NSString *, NSString *> *)dialCodes {
	static NSDictionary *codes = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		codes = @{@"US" : @"+1", @"CA" : @"+1", @"GB" : @"+44", @"UA" : @"+380", @"PL" : @"+48", @"DE" : @"+49", @"FR" : @"+33", @"IT" : @"+39", @"ES" : @"+34", @"NL" : @"+31", @"BE" : @"+32", @"CH" : @"+41", @"AT" : @"+43", @"SE" : @"+46", @"NO" : @"+47", @"DK" : @"+45", @"FI" : @"+358", @"PT" : @"+351", @"GR" : @"+30", @"IE" : @"+353", @"CZ" : @"+420", @"SK" : @"+421", @"HU" : @"+36", @"RO" : @"+40", @"BG" : @"+359", @"RS" : @"+381", @"HR" : @"+385", @"SI" : @"+386", @"LT" : @"+370", @"LV" : @"+371", @"EE" : @"+372", @"MD" : @"+373", @"RU" : @"+7", @"KZ" : @"+7", @"BY" : @"+375", @"GE" : @"+995", @"AM" : @"+374", @"AZ" : @"+994", @"TR" : @"+90", @"IL" : @"+972", @"AE" : @"+971", @"SA" : @"+966", @"EG" : @"+20", @"ZA" : @"+27", @"NG" : @"+234", @"KE" : @"+254", @"IN" : @"+91", @"PK" : @"+92", @"BD" : @"+880", @"CN" : @"+86", @"JP" : @"+81", @"KR" : @"+82", @"HK" : @"+852", @"SG" : @"+65", @"MY" : @"+60", @"TH" : @"+66", @"VN" : @"+84", @"ID" : @"+62", @"PH" : @"+63", @"AU" : @"+61", @"NZ" : @"+64", @"BR" : @"+55", @"AR" : @"+54", @"CL" : @"+56", @"CO" : @"+57", @"PE" : @"+51", @"MX" : @"+52", @"VE" : @"+58"};
	});
	return codes;
}

+ (NSString *)dialCodeForCountryId:(NSString *)countryId {
	return countryId.length ? [self dialCodes][countryId] : nil;
}

+ (NSString *)countryIdForDialCode:(NSString *)dialCode preferring:(NSString *)preferredId {
	NSDictionary *codes = [self dialCodes];
	if (preferredId.length && [[codes objectForKey:preferredId] isEqualToString:dialCode])
		return preferredId;
	for (NSString *countryId in codes) {
		if ([[codes objectForKey:countryId] isEqualToString:dialCode])
			return countryId;
	}
	return nil;
}

+ (NSString *)fullPhoneForDialDigits:(NSString *)dialDigits nationalDigits:(NSString *)nationalDigits {
	return [NSString stringWithFormat:@"+%@%@", dialDigits ?: @"", [self digitsOnly:nationalDigits ?: @""]];
}

+ (NSString *)digitsOnly:(NSString *)string {
	if (string.length == 0)
		return @"";
	NSMutableString *result = [NSMutableString stringWithCapacity:string.length];
	for (NSInteger i = 0; i < string.length; i++) {
		unichar c = [string characterAtIndex:i];
		if (c >= '0' && c <= '9')
			[result appendFormat:@"%C", c];
	}
	return result;
}

+ (NSString *)digitsOnly:(NSString *)string limit:(NSUInteger)limit {
	NSMutableString *result = [NSMutableString string];
	for (NSInteger i = 0; i < string.length && result.length < limit; i++) {
		unichar c = [string characterAtIndex:i];
		if (c >= '0' && c <= '9')
			[result appendFormat:@"%C", c];
	}
	return result;
}

+ (BOOL)hasSubmittableInput:(NSString *)text
                    forStep:(TGLoginStep)step
                 codeIsText:(BOOL)codeIsText
         expectedCodeLength:(NSInteger)expectedCodeLength
                countryCode:(NSString *)countryCode {
	switch (step) {
		case TGLoginStepPhone:
			return [self digitsOnly:text].length >= 4 && [self digitsOnly:countryCode].length >= 1;
		case TGLoginStepCode:
			return codeIsText ? text.length >= 2 : [self digitsOnly:text].length >= expectedCodeLength;
		case TGLoginStepRegistration:
			return text.length > 0;
		case TGLoginStepEmail:
			return [text rangeOfString:@"@"].location != NSNotFound && text.length >= 5;
		case TGLoginStepEmailCode:
		case TGLoginStepRecoveryCode:
			return text.length >= 4;
		default:
			return text.length > 0;
	}
}

+ (NSInteger)codeLengthForReportedLength:(NSInteger)reported {
	return reported > 0 ? reported : TGLoginDefaultCodeLength;
}

- (void)applyCodeKind:(TGLoginCodeKind)kind {
	switch (kind) {
		case TGLoginCodeKindNumeric:
			self.codeIsText = NO;
			self.codeIsPhrase = NO;
			break;
		case TGLoginCodeKindWord:
			self.codeIsText = YES;
			self.codeIsPhrase = NO;
			break;
		case TGLoginCodeKindPhrase:
			self.codeIsText = YES;
			self.codeIsPhrase = YES;
			break;
	}
}

- (void)beginCountdownForTimeout:(NSInteger)timeout {
	self.resendSeconds = timeout;
	self.callRequestState = 0;
}

- (BOOL)isCountingDown {
	return self.resendSeconds > 0;
}

+ (TGLoginForgotOutcome)forgotOutcomeForError:(BOOL)failed {
	return failed ? TGLoginForgotOutcomeResetOptions : TGLoginForgotOutcomeRecovery;
}

+ (BOOL)deletionConfirmedForAlertTag:(NSInteger)tag
						 buttonIndex:(NSInteger)buttonIndex
						   deleteTag:(NSInteger)deleteTag
					deleteButtonIndex:(NSInteger)deleteButtonIndex {
	return tag == deleteTag && buttonIndex == deleteButtonIndex;
}

+ (BOOL)errorShowsFloodWaitForRetryAfterSeconds:(NSInteger)retryAfterSeconds {
	return retryAfterSeconds >= 0;
}

+ (TGLoginStep)newPasswordStepAfter:(TGLoginStep)step {
	switch (step) {
		case TGLoginStepNewPassword:
			return TGLoginStepNewPasswordConfirm;
		case TGLoginStepNewPasswordConfirm:
			return TGLoginStepNewPasswordHint;
		default:
			return step;
	}
}

+ (BOOL)confirmationMatches:(NSString *)typed pendingPassword:(NSString *)pending {
	return pending.length > 0 && [typed isEqualToString:pending];
}

+ (BOOL)hintIsAllowed:(NSString *)hint forPassword:(NSString *)password {
	return hint.length == 0 || ![hint isEqualToString:password];
}

+ (BOOL)canFinishNewPasswordWithRecoveryCode:(NSString *)code password:(NSString *)password {
	return code.length > 0 && password.length > 0;
}

+ (BOOL)emailPatternAccepted:(NSString *)pattern {
	return pattern.length > 0;
}

+ (NSString *)termsPopupMessageWhenShown:(BOOL)shown text:(NSString *)text minAgeLine:(NSString *)minAgeLine {
	if (!shown)
		return nil;
	NSMutableString *message = [NSMutableString string];
	if (text.length > 0)
		[message appendString:text];
	if (minAgeLine.length > 0) {
		if (message.length > 0)
			[message appendString:@"\n\n"];
		[message appendString:minAgeLine];
	}
	return message.length > 0 ? message : nil;
}

+ (NSString *)trimmedRegistrationName:(NSString *)typed {
	return typed.length ? [typed stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] : @"";
}

- (BOOL)applyEmailResetState:(TGLoginEmailResetState)state resetIn:(NSInteger)resetIn {
	switch (state) {
		case TGLoginEmailResetStatePending:
			self.suppressResendButton = NO;
			self.resendSeconds = resetIn;
			return resetIn > 0;
		case TGLoginEmailResetStateAvailable:
			self.suppressResendButton = NO;
			self.resendSeconds = 0;
			return NO;
		case TGLoginEmailResetStateUnavailable:
			self.suppressResendButton = YES;
			self.resendSeconds = 0;
			return NO;
	}
	return NO;
}

@end
