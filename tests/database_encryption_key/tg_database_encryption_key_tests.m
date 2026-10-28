#import "tg_database_encryption_key_tests.h"
#import "TGDatabaseEncryptionKey.h"
#import "TGStrings.h"

TGTestOutcome TGDatabaseEncryptionKeyTestDecideGeneratesNewKeyOnFreshInstall(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDatabaseEncryptionKeyDecision decision = TGDatabaseEncryptionKeyDecide(NO, NO);

	TGTestExpectEqualInteger(&outcome, decision, TGDatabaseEncryptionKeyDecisionGenerateNewKey,
		"a fresh install with no key and no database must generate a new key");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestDecideLeavesUnsetWhenDatabaseExistsWithoutKey(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDatabaseEncryptionKeyDecision decision = TGDatabaseEncryptionKeyDecide(NO, YES);

	TGTestExpectEqualInteger(&outcome, decision, TGDatabaseEncryptionKeyDecisionLeaveUnset,
		"an existing unencrypted database with no key yet must be left unencrypted, never encrypted after the fact");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestDecideReusesExistingKeyWhenDatabaseExists(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDatabaseEncryptionKeyDecision decision = TGDatabaseEncryptionKeyDecide(YES, YES);

	TGTestExpectEqualInteger(&outcome, decision, TGDatabaseEncryptionKeyDecisionUseExistingKey,
		"a database that was already encrypted on a previous launch must keep using the same key");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestDecideReusesExistingKeyEvenWithoutDatabase(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDatabaseEncryptionKeyDecision decision = TGDatabaseEncryptionKeyDecide(YES, NO);

	TGTestExpectEqualInteger(&outcome, decision, TGDatabaseEncryptionKeyDecisionUseExistingKey,
		"a key already in the keychain must never be regenerated, even if the database file is not there yet");

	return outcome;
}

static NSData *TGDatabaseEncryptionKeyTestKey(uint8_t fill) {
	NSMutableData *key = [NSMutableData dataWithLength:32];
	uint8_t *bytes = key.mutableBytes;
	for (NSUInteger i = 0; i < key.length; i++)
		bytes[i] = fill;
	return key;
}

TGTestOutcome TGDatabaseEncryptionKeyTestPersistedWhenReadBackMatches(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSData *written = TGDatabaseEncryptionKeyTestKey(1);

	TGTestExpectTrue(&outcome, TGDatabaseEncryptionKeyPersisted(written, TGDatabaseEncryptionKeyTestKey(1)),
		"a key that reads back equal to the key just written has persisted");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestNotPersistedWhenReadBackMissing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGDatabaseEncryptionKeyPersisted(TGDatabaseEncryptionKeyTestKey(1), nil),
		"a key that is not visible when read back after the write has not persisted, and must not be used");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestNotPersistedWhenReadBackDiffers(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGDatabaseEncryptionKeyPersisted(TGDatabaseEncryptionKeyTestKey(1), TGDatabaseEncryptionKeyTestKey(2)),
		"a read back that returns another key has not persisted the key that was written");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestNotPersistedWhenNothingWritten(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGDatabaseEncryptionKeyPersisted(nil, nil),
		"nothing written and nothing read back is not a persisted key");
	TGTestExpectTrue(&outcome, !TGDatabaseEncryptionKeyPersisted([NSData data], [NSData data]),
		"an empty key is never a persisted key");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestRejectedKeyMapsFromWrongKey401Only(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *wrong = @"Wrong database encryption key";
	TGTestExpectEqualInteger(&outcome, TGDatabaseEncryptionKeyErrorForTDLibError(401, wrong), TGDatabaseEncryptionKeyErrorWrongKey,
		"TDLib's 401 for a wrong database key must map to the rejected key state");
	TGTestExpectEqualInteger(&outcome, TGDatabaseEncryptionKeyErrorForTDLibError(400, wrong), TGDatabaseEncryptionKeyErrorNone,
		"the same message under another code is not a rejected key");
	TGTestExpectEqualInteger(&outcome, TGDatabaseEncryptionKeyErrorForTDLibError(401, @"PASSWORD_HASH_INVALID"), TGDatabaseEncryptionKeyErrorNone,
		"another 401 is not a rejected key");
	TGTestExpectEqualInteger(&outcome, TGDatabaseEncryptionKeyErrorForTDLibError(401, nil), TGDatabaseEncryptionKeyErrorNone,
		"a 401 without a message is not a rejected key");

	return outcome;
}

TGTestOutcome TGDatabaseEncryptionKeyTestErrorMessagesAreLocalized(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *storage = TGDatabaseEncryptionKeyErrorMessage(TGDatabaseEncryptionKeyErrorKeychainNotPersisting);
	TGTestExpectTrue(&outcome, [storage isEqualToString:TGStr_Login_SecureStorageUnavailable()],
		"a key that did not persist is reported as secure storage not being available");
	NSString *rejected = TGDatabaseEncryptionKeyErrorMessage(TGDatabaseEncryptionKeyErrorWrongKey);
	TGTestExpectTrue(&outcome, [rejected isEqualToString:TGStr_Login_LocalDataKeyRejected()],
		"a rejected key is reported with the explanation and the reset");

	return outcome;
}
