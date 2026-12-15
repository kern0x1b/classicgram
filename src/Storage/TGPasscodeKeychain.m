#import "TGPasscodeKeychain.h"
#import <Security/Security.h>
#import <CommonCrypto/CommonDigest.h>
#import <CommonCrypto/CommonCryptor.h>
#import <CommonCrypto/CommonKeyDerivation.h>

static NSString *const TGPasscodeService = @"kuzm.ig.telegram.passcode";
static NSString *const TGPasscodeAccount = @"local";

enum { kPasscodeSaltLength = 16 };
enum { kPasscodeDigestLength = 32 };
static const uint32_t kPasscodeRounds = 8000;

static NSMutableDictionary *TGPasscodeKeychainQuery(void) {
	NSMutableDictionary *query = [NSMutableDictionary dictionary];
	[query setObject:(__bridge id)kSecClassGenericPassword
			  forKey:(__bridge id)kSecClass];
	[query setObject:TGPasscodeService forKey:(__bridge id)kSecAttrService];
	[query setObject:TGPasscodeAccount forKey:(__bridge id)kSecAttrAccount];
	return query;
}

NSDictionary *TGPasscodeKeychainReadRecord(OSStatus *outStatus) {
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

BOOL TGPasscodeKeychainDeleteRecord(void) {
	OSStatus status = SecItemDelete((__bridge CFDictionaryRef)TGPasscodeKeychainQuery());
	if (status == errSecSuccess || status == errSecItemNotFound)
		return YES;
	NSLog(@"passcode: keychain delete failed (%d)", (int)status);
	return NO;
}

BOOL TGPasscodeKeychainWriteRecord(NSDictionary *record) {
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

NSDictionary *TGPasscodeMakeRecord(NSString *passcode, BOOL simple) {
	if (!passcode.length)
		return nil;
	NSData *salt = TGPasscodeSalt();
	NSData *digest = TGPasscodeDerive(passcode, salt, kPasscodeRounds);
	if (!digest)
		return nil;
	return @{@"salt" : salt,
		@"digest" : digest,
		@"rounds" : @(kPasscodeRounds),
		@"simple" : @(simple)};
}

NSDictionary *TGPasscodeMakeLegacyRecord(NSString *legacyDigest) {
	return @{@"legacy" : legacyDigest, @"simple" : @NO};
}

BOOL TGPasscodeRecordMatches(NSDictionary *record, NSString *passcode) {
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
