#import "TGPasscodeLock.h"
#import "TGNotificationCatalog.h"
#import "TGPasscodeKeychain.h"
#import "TGPasscodeLockoutState.h"
#import "TGPreferences.h"
#import <QuartzCore/QuartzCore.h>

NSString *const TGPasscodeLockDidUnlockNotification = @"TGPasscodeLockDidUnlockNotification";

@interface TGPasscodeLock ()
@property (nonatomic, strong) NSDictionary *record;
@property (nonatomic, assign) BOOL recordLoaded;
@property (nonatomic, assign) BOOL locked;
@property (nonatomic, assign) BOOL covering;
@property (nonatomic, assign) NSTimeInterval leftAt;
@end

@implementation TGPasscodeLock

+ (instancetype)shared {
	static TGPasscodeLock *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		shared = [[TGPasscodeLock alloc] init];
	});
	return shared;
}

#pragma mark - stored state

- (void)prefetchRecordInBackground {
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		[self currentRecord];
	});
}

- (NSDictionary *)currentRecord {
	@synchronized (self) {
		if (self.recordLoaded)
			return self.record;

		OSStatus status = errSecSuccess;
		NSDictionary *stored = TGPasscodeKeychainReadRecord(&status);
		if (stored) {
			self.record = stored;
			self.recordLoaded = YES;
			return self.record;
		}

		[self migrateLegacyDigest];
		if (self.record || status == errSecItemNotFound)
			self.recordLoaded = YES;
		return self.record;
	}
}

- (void)migrateLegacyDigest {
	id legacy = [TGPreferences passcodeLegacyDigest];
	if (![legacy isKindOfClass:[NSString class]] || ![legacy length])
		return;
	NSDictionary *record = TGPasscodeMakeLegacyRecord(legacy);
	self.record = record;
	if (!TGPasscodeKeychainWriteRecord(record))
		return;
	[TGPreferences setPasscodeLegacyDigest:nil];
}

- (BOOL)isSet {
	return [self currentRecord] != nil;
}

- (BOOL)isSimple {
	NSNumber *simple = [[self currentRecord] objectForKey:@"simple"];
	return simple ? simple.boolValue : YES;
}

- (BOOL)matches:(NSString *)passcode {
	NSDictionary *record = [self currentRecord];
	if (!record)
		return YES;
	return TGPasscodeRecordMatches(record, passcode);
}

- (BOOL)setPasscode:(NSString *)passcode simple:(BOOL)simple {
	if (!passcode.length)
		return [self removePasscode];

	NSDictionary *record = TGPasscodeMakeRecord(passcode, simple);
	if (!record || !TGPasscodeKeychainWriteRecord(record))
		return NO;
	if ([TGPreferences passcodeLegacyDigest])
		[TGPreferences setPasscodeLegacyDigest:nil];
	@synchronized (self) {
		self.record = record;
		self.recordLoaded = YES;
	}
	[self resetFailedAttempts];
	return YES;
}

#pragma mark - failed-attempt lockout

- (NSInteger)failedAttempts {
	return [TGPreferences passcodeFailedAttempts];
}

- (NSTimeInterval)lastFailureAt {
	return [TGPreferences passcodeLastFailureAt];
}

- (NSTimeInterval)lastFailureMonotonic {
	return [TGPreferences passcodeLastFailureMonotonic];
}

- (void)registerFailedAttempt {
	[TGPreferences setPasscodeLastFailureAt:[NSDate timeIntervalSinceReferenceDate]];
	[TGPreferences setPasscodeLastFailureMonotonic:CACurrentMediaTime()];
	[TGPreferences setPasscodeFailedAttempts:[self failedAttempts] + 1];
}

- (void)resetFailedAttempts {
	if (![self failedAttempts])
		return;
	[TGPreferences setPasscodeLastFailureAt:0];
	[TGPreferences setPasscodeLastFailureMonotonic:0];
	[TGPreferences setPasscodeFailedAttempts:0];
}

- (NSTimeInterval)lockoutRemainingSeconds {
	return TGPasscodeLockoutRemainingSeconds([self failedAttempts], [self lastFailureAt],
		[NSDate timeIntervalSinceReferenceDate], [self lastFailureMonotonic], CACurrentMediaTime());
}

- (BOOL)attemptUnlock:(NSString *)passcode {
	if ([self lockoutRemainingSeconds] > 0)
		return NO;
	if ([self matches:passcode]) {
		[self resetFailedAttempts];
		return YES;
	}
	[self registerFailedAttempt];
	return NO;
}

- (BOOL)removePasscode {
	if (!TGPasscodeKeychainDeleteRecord())
		return NO;
	if ([TGPreferences passcodeLegacyDigest])
		[TGPreferences setPasscodeLegacyDigest:nil];
	@synchronized (self) {
		self.record = nil;
		self.recordLoaded = YES;
	}
	self.locked = NO;
	self.covering = NO;
	[self resetFailedAttempts];
	[self postPresentationVisible:NO askForIt:NO animated:NO];
	return YES;
}

- (NSInteger)autoLockSeconds {
	return [TGPreferences passcodeAutoLockSeconds];
}

- (void)setAutoLockSeconds:(NSInteger)seconds {
	[TGPreferences setPasscodeAutoLockSeconds:seconds];
}

- (BOOL)isLocked {
	return self.locked;
}

- (BOOL)isLockedOrWillLockOnReturn {
	if (![self isSet])
		return NO;
	if (self.locked)
		return YES;
	NSInteger grace = [self autoLockSeconds];
	if (grace <= 0)
		return YES;
	NSTimeInterval away = [NSDate timeIntervalSinceReferenceDate] - self.leftAt;
	return away >= (NSTimeInterval)grace;
}

#pragma mark - presentation

- (void)postPresentationVisible:(BOOL)visible askForIt:(BOOL)askForIt animated:(BOOL)animated {
	[TGPasscodeLockPresentationChanged postObject:nil visible:visible askForIt:askForIt animated:animated];
}

- (void)didFinishUnlockAnimation {
	[TGPasscodeLockDidUnlock postObject:nil];
}

- (void)finishUnlock {
	self.locked = NO;
	self.covering = NO;
	[self postPresentationVisible:NO askForIt:NO animated:YES];
}

#pragma mark - lifecycle

- (void)showLockedAskingForIt:(BOOL)askForIt {
	[self postPresentationVisible:YES askForIt:askForIt animated:NO];
}

- (void)applicationDidFinishLaunching {
	if (![self isSet])
		return;
	self.locked = YES;
	[self showLockedAskingForIt:YES];
}

- (void)applicationWillResignActive {
	self.leftAt = [NSDate timeIntervalSinceReferenceDate];
	if (![self isSet] || self.locked)
		return;
	self.covering = YES;
	[self showLockedAskingForIt:NO];
}

- (void)applicationDidEnterBackground {
	self.leftAt = [NSDate timeIntervalSinceReferenceDate];
}

- (void)applicationWillEnterForeground {
	if (![self isSet])
		return;
	NSTimeInterval away = [NSDate timeIntervalSinceReferenceDate] - self.leftAt;
	NSInteger grace = [self autoLockSeconds];
	if (!self.locked && grace > 0 && away < (NSTimeInterval)grace)
		return;
	self.locked = YES;
	self.covering = NO;
	[self showLockedAskingForIt:YES];
}

- (void)applicationDidBecomeActive {
	if (self.locked) {
		[self showLockedAskingForIt:YES];
		return;
	}
	if (self.covering) {
		if ([self isLockedOrWillLockOnReturn]) {
			self.locked = YES;
			self.covering = NO;
			[self showLockedAskingForIt:YES];
			return;
		}
		self.covering = NO;
		[self postPresentationVisible:NO askForIt:NO animated:NO];
	}
}

@end
