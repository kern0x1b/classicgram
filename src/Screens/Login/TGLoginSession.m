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

@end
