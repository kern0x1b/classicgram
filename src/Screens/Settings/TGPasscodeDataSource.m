#import "TGPasscodeDataSource.h"
#import "TGPasscodeContent.h"

@implementation TGPasscodeDataSource

- (TGPasscodeContent *)content {
	return [[TGPasscodeContent alloc] init];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

- (BOOL)isPasscodeSet {
	return self.passcodeSet;
}

- (BOOL)isSimplePasscode {
	return self.simple;
}

- (NSInteger)autoLockSeconds {
	return self.autoLockSeconds;
}

- (void)setPasscodeLockOn:(BOOL)on {
	if (self.onSetPasscodeLock)
		self.onSetPasscodeLock(on);
}

- (void)setSimplePasscodeOn:(BOOL)on {
	if (self.onSetSimplePasscode)
		self.onSetSimplePasscode(on);
}

- (void)setAutoLockSeconds:(NSInteger)seconds {
	if (self.onSetAutoLockSeconds)
		self.onSetAutoLockSeconds(seconds);
}

- (void)changePasscode {
	if (self.onChangePasscode)
		self.onChangePasscode();
}

@end
