#import "tg_secret_chat_derivation_tests.h"
#import "TDFixtures.h"
#import "../../src/TDLibClient/TGSecretChatDerivation.h"
#import "TDChatType.h"
#import "TDSecretChat.h"
#import "TDSecretChatState.h"

TGTestOutcome TGSecretChatDerivationTestSecretIdForType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatType *secret = [TDChatType objectWithJSON:TDFixtureJSON(@"chatTypeSecret", @{ @"secret_chat_id" : @7, @"user_id" : @42})];
	TGTestExpectEqualInteger(&outcome, TGSecretChatSecretIdForType(secret), 7,
			"a secret chat type carries its secret chat id");
	TGTestExpectEqualLongLong(&outcome, TGSecretChatPeerUserIdForType(secret), 42,
			"a secret chat type carries its peer user id");

	TDChatType *privateChat = [TDChatType objectWithJSON:TDFixtureJSON(@"chatTypePrivate", @{ @"user_id" : @42})];
	TGTestExpectEqualInteger(&outcome, TGSecretChatSecretIdForType(privateChat), 0,
			"a private chat is not a secret chat, so it has no secret chat id");
	TGTestExpectEqualLongLong(&outcome, TGSecretChatPeerUserIdForType(privateChat), 0,
			"a private chat has no secret peer user id");
	TGTestExpectEqualInteger(&outcome, TGSecretChatSecretIdForType(nil), 0,
			"no chat type means no secret chat id");

	return outcome;
}

TGTestOutcome TGSecretChatDerivationTestStatusForState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForState(TDSecretChatStateKindSecretChatStateReady, NO),
			TGSecretChatStatusNone, "a ready secret chat has no status line");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForState(TDSecretChatStateKindSecretChatStateClosed, NO),
			TGSecretChatStatusRejected, "a closed secret chat is rejected");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForState(TDSecretChatStateKindSecretChatStatePending, YES),
			TGSecretChatStatusAwaitingEncryption, "an outgoing pending secret chat awaits encryption");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForState(TDSecretChatStateKindSecretChatStatePending, NO),
			TGSecretChatStatusProcessing, "an incoming pending secret chat is being processed");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForState(TDSecretChatStateKindUnknown, NO),
			TGSecretChatStatusUnknown, "an unknown secret chat state has no known status");

	return outcome;
}

TGTestOutcome TGSecretChatDerivationTestKeyGridCells(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableData *hash = [NSMutableData dataWithLength:36];
	unsigned char *bytes = hash.mutableBytes;
	for (NSInteger i = 0; i < 36; i++)
		bytes[i] = 0xE4;
	NSArray *cells = TGSecretKeyGridCells(hash);
	TGTestExpectEqualInteger(&outcome, (NSInteger)cells.count, 144,
			"a 36-byte key hash fills the 144-cell grid");
	TGTestExpectEqualInteger(&outcome, [cells[0] integerValue], 3,
			"0xE4 starts with the two bits 11 in the first cell");
	TGTestExpectEqualInteger(&outcome, [cells[1] integerValue], 2,
			"0xE4 continues with the bits 10 in the second cell");
	TGTestExpectEqualInteger(&outcome, [cells[2] integerValue], 1,
			"0xE4 continues with the bits 01 in the third cell");
	TGTestExpectEqualInteger(&outcome, [cells[3] integerValue], 0,
			"0xE4 ends with the bits 00 in the fourth cell");

	NSMutableData *tooShort = [NSMutableData dataWithLength:35];
	TGTestExpectTrue(&outcome, TGSecretKeyGridCells(tooShort) == nil,
			"a key hash shorter than 36 bytes has no grid");
	TGTestExpectTrue(&outcome, TGSecretKeyGridCells(nil) == nil,
			"a missing key hash has no grid");

	return outcome;
}
