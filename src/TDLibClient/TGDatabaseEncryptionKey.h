#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGDatabaseEncryptionKeyDecision) {
	TGDatabaseEncryptionKeyDecisionUseExistingKey,
	TGDatabaseEncryptionKeyDecisionGenerateNewKey,
	TGDatabaseEncryptionKeyDecisionLeaveUnset,
};

typedef NS_ENUM(NSInteger, TGDatabaseEncryptionKeyError) {
	TGDatabaseEncryptionKeyErrorNone,
	TGDatabaseEncryptionKeyErrorKeychainNotPersisting,
	TGDatabaseEncryptionKeyErrorWrongKey,
};

FOUNDATION_EXPORT TGDatabaseEncryptionKeyDecision TGDatabaseEncryptionKeyDecide(
	BOOL keyExistsInKeychain, BOOL databaseFileExists);
FOUNDATION_EXPORT BOOL TGDatabaseEncryptionKeyPersisted(NSData *written, NSData *readBack);
FOUNDATION_EXPORT TGDatabaseEncryptionKeyError TGDatabaseEncryptionKeyErrorForTDLibError(NSInteger code, NSString *message);
FOUNDATION_EXPORT NSString *TGDatabaseEncryptionKeyErrorMessage(TGDatabaseEncryptionKeyError error);

@interface TGDatabaseEncryptionKey : NSObject

+ (NSData *)obtainKeyForDatabaseDirectory:(NSString *)databaseDirectory scope:(NSString *)scope error:(TGDatabaseEncryptionKeyError *)error;
+ (void)deleteKeyForScope:(NSString *)scope;

@end
