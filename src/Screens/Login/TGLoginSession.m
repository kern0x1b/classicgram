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
