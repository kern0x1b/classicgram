#import "TGPasscodeLock.h"
#import "TGNotificationCatalog.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGDevice.h"
#import "TGPasscodeLockoutState.h"
#import "TGPreferences.h"
#import <Security/Security.h>
#import <CommonCrypto/CommonDigest.h>
#import <CommonCrypto/CommonCryptor.h>
#import <CommonCrypto/CommonKeyDerivation.h>
#import <QuartzCore/QuartzCore.h>
#import "TGImageRender.h"

NSString *const TGPasscodeLockDidUnlockNotification = @"TGPasscodeLockDidUnlockNotification";

static NSString *const TGPasscodeService = @"kuzm.ig.telegram.passcode";
static NSString *const TGPasscodeAccount = @"local";

enum { kPasscodeSaltLength = 16 };
enum { kPasscodeDigestLength = 32 };
static const uint32_t kPasscodeRounds = 8000;
static const NSUInteger kPasscodeSimpleLength = 4;

#pragma mark - keychain

static NSMutableDictionary *TGPasscodeKeychainQuery(void) {
	NSMutableDictionary *query = [NSMutableDictionary dictionary];
	[query setObject:(__bridge id)kSecClassGenericPassword
			  forKey:(__bridge id)kSecClass];
	[query setObject:TGPasscodeService forKey:(__bridge id)kSecAttrService];
	[query setObject:TGPasscodeAccount forKey:(__bridge id)kSecAttrAccount];
	return query;
}

static NSDictionary *TGPasscodeKeychainRead(OSStatus *outStatus) {
	NSMutableDictionary *query = TGPasscodeKeychainQuery();
	[query setObject:(__bridge id)kCFBooleanTrue forKey:(__bridge id)kSecReturnData];
	[query setObject:(__bridge id)kSecMatchLimitOne forKey:(__bridge id)kSecMatchLimit];

	CFTypeRef found = NULL;
	OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &found);
	if (outStatus)
		*outStatus = status;
	if (status != errSecSuccess) {
		if (status != errSecItemNotFound)
			NSLog(@"passcode: keychain read failed (%d)", (int)status);
		if (found)
			CFRelease(found);
		return nil;
	}

	NSData *data = (__bridge_transfer NSData *)found;
	if (!data.length)
		return nil;
	id record = [NSPropertyListSerialization propertyListWithData:data options:NSPropertyListImmutable format:NULL error:NULL];
	return [record isKindOfClass:[NSDictionary class]] ? record : nil;
}

static BOOL TGPasscodeKeychainDelete(void) {
	OSStatus status = SecItemDelete((__bridge CFDictionaryRef)TGPasscodeKeychainQuery());
	if (status == errSecSuccess || status == errSecItemNotFound)
		return YES;
	NSLog(@"passcode: keychain delete failed (%d)", (int)status);
	return NO;
}

static BOOL TGPasscodeKeychainWrite(NSDictionary *record) {
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:record format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
	if (!data.length)
		return NO;

	NSDictionary *changes = @{(__bridge id)kSecValueData : data,
		(__bridge id)kSecAttrAccessible :
			(__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly};
	OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)TGPasscodeKeychainQuery(),
		(__bridge CFDictionaryRef)changes);
	if (status == errSecSuccess)
		return YES;
	if (status != errSecItemNotFound) {
		NSLog(@"passcode: keychain update failed (%d)", (int)status);
		return NO;
	}

	NSMutableDictionary *item = TGPasscodeKeychainQuery();
	[item setObject:data forKey:(__bridge id)kSecValueData];
	[item setObject:(__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
			 forKey:(__bridge id)kSecAttrAccessible];

	status = SecItemAdd((__bridge CFDictionaryRef)item, NULL);
	if (status == errSecDuplicateItem) {
		SecItemDelete((__bridge CFDictionaryRef)TGPasscodeKeychainQuery());
		status = SecItemAdd((__bridge CFDictionaryRef)item, NULL);
	}
	if (status == errSecSuccess)
		return YES;
	NSLog(@"passcode: keychain write failed (%d)", (int)status);
	return NO;
}

#pragma mark - digest

static NSData *TGPasscodeSalt(void) {
	uint8_t bytes[kPasscodeSaltLength];
	if (SecRandomCopyBytes(kSecRandomDefault, kPasscodeSaltLength, bytes) != 0)
		for (NSInteger i = 0; i < kPasscodeSaltLength; i++)
			bytes[i] = (uint8_t)arc4random();
	return [NSData dataWithBytes:bytes length:kPasscodeSaltLength];
}

static NSData *TGPasscodeDerive(NSString *passcode, NSData *salt, uint32_t rounds) {
	if (!passcode)
		return nil;
	NSData *text = [passcode dataUsingEncoding:NSUTF8StringEncoding];
	uint8_t out[kPasscodeDigestLength];
	int result = CCKeyDerivationPBKDF(kCCPBKDF2, text.bytes, text.length,
		salt.bytes, salt.length, kCCPRFHmacAlgSHA256, rounds,
		out, kPasscodeDigestLength);
	if (result != kCCSuccess)
		return nil;
	return [NSData dataWithBytes:out length:kPasscodeDigestLength];
}

static NSString *TGPasscodeLegacyDigest(NSString *passcode) {
	if (!passcode)
		return nil;
	NSData *data = [[NSString stringWithFormat:@"tg.passcode.%@", passcode]
		dataUsingEncoding:NSUTF8StringEncoding];
	unsigned char out[CC_SHA1_DIGEST_LENGTH];
	CC_SHA1(data.bytes, (CC_LONG)data.length, out);
	NSMutableString *hex = [NSMutableString string];
	for (NSInteger i = 0; i < CC_SHA1_DIGEST_LENGTH; i++)
		[hex appendFormat:@"%02x", out[i]];
	return hex;
}

static BOOL TGPasscodeDataEqual(NSData *left, NSData *right) {
	if (left.length != right.length || !left.length)
		return NO;
	const uint8_t *a = left.bytes;
	const uint8_t *b = right.bytes;
	uint8_t difference = 0;
	for (NSInteger i = 0; i < left.length; i++)
		difference |= a[i] ^ b[i];
	return difference == 0;
}

#pragma mark - artwork


#pragma mark - the lock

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
		NSDictionary *stored = TGPasscodeKeychainRead(&status);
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
	NSDictionary *record = @{@"legacy" : legacy, @"simple" : @NO};
	self.record = record;
	if (!TGPasscodeKeychainWrite(record))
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

	NSString *legacy = [record objectForKey:@"legacy"];
	if ([legacy isKindOfClass:[NSString class]])
		return [legacy isEqualToString:TGPasscodeLegacyDigest(passcode)];

	NSData *salt = [record objectForKey:@"salt"];
	NSData *digest = [record objectForKey:@"digest"];
	NSNumber *rounds = [record objectForKey:@"rounds"];
	if (![salt isKindOfClass:[NSData class]] || ![digest isKindOfClass:[NSData class]])
		return NO;
	return TGPasscodeDataEqual(digest,
		TGPasscodeDerive(passcode, salt, rounds ? rounds.unsignedIntValue : kPasscodeRounds));
}

- (BOOL)setPasscode:(NSString *)passcode simple:(BOOL)simple {
	if (!passcode.length)
		return [self removePasscode];

	NSData *salt = TGPasscodeSalt();
	NSData *digest = TGPasscodeDerive(passcode, salt, kPasscodeRounds);
	if (!digest)
		return NO;

	NSDictionary *record = @{@"salt" : salt,
		@"digest" : digest,
		@"rounds" : @(kPasscodeRounds),
		@"simple" : @(simple)};
	if (!TGPasscodeKeychainWrite(record))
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
	if (!TGPasscodeKeychainDelete())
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
	[self hideWindow];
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

#pragma mark - the window

- (void)showWindowLocked:(BOOL)askForIt {
	[TGPasscodeLockPresentRequested postObject:nil askForIt:askForIt];
}

- (void)hideWindow {
	[TGPasscodeLockHideRequested postObject:nil];
}

- (void)finishUnlock {
	self.locked = NO;
	self.covering = NO;
	[TGPasscodeLockUnlockAnimationRequested postObject:nil];
}

- (void)unlockAnimationDidFinish {
	[TGPasscodeLockDidUnlock postObject:nil];
}

#pragma mark - lifecycle

- (void)applicationDidFinishLaunching {
	if (![self isSet])
		return;
	self.locked = YES;
	[self showWindowLocked:YES];
}

- (void)applicationWillResignActive {
	self.leftAt = [NSDate timeIntervalSinceReferenceDate];
	if (![self isSet] || self.locked)
		return;
	self.covering = YES;
	[self showWindowLocked:NO];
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
	[self showWindowLocked:YES];
}

- (void)applicationDidBecomeActive {
	if (self.locked) {
		[self showWindowLocked:YES];
		return;
	}
	if (self.covering) {
		if ([self isLockedOrWillLockOnReturn]) {
			self.locked = YES;
			self.covering = NO;
			[self showWindowLocked:YES];
			return;
		}
		self.covering = NO;
		[self hideWindow];
	}
}

@end
