#import "tg_secret_chat_derivation_tests.h"
#import "TDFixtures.h"
#import "../../src/TDLibClient/TGSecretChatDerivation.h"
#import "TDChatType.h"
#import "TDSecretChat.h"
#import "TDSecretChatState.h"

TGTestOutcome TGSecretChatDerivationTestStateNames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGSecretChatStateName(TDSecretChatStateKindSecretChatStateReady) isEqualToString:@"ready"],
			"a ready secret chat reads as ready");
	TGTestExpectTrue(&outcome, [TGSecretChatStateName(TDSecretChatStateKindSecretChatStateClosed) isEqualToString:@"closed"],
			"a closed secret chat reads as closed");
	TGTestExpectTrue(&outcome, [TGSecretChatStateName(TDSecretChatStateKindSecretChatStatePending) isEqualToString:@"pending"],
			"a pending secret chat reads as pending");
	TGTestExpectTrue(&outcome, TGSecretChatStateName(TDSecretChatStateKindUnknown) == nil,
			"an unknown state has no name, so it cannot be turned into a state");

	return outcome;
}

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

	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForStateName(@"ready", NO), TGSecretChatStatusNone,
			"a ready secret chat has no status to show");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForStateName(@"closed", YES), TGSecretChatStatusRejected,
			"a closed secret chat shows that the other side rejected it");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForStateName(@"pending", YES), TGSecretChatStatusAwaitingEncryption,
			"a chat this account started and that is pending waits for the other side");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForStateName(@"pending", NO), TGSecretChatStatusProcessing,
			"a pending chat started by the other side is still being processed");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForStateName(nil, NO), TGSecretChatStatusUnknown,
			"a missing state is unknown rather than ready");
	TGTestExpectEqualInteger(&outcome, TGSecretChatStatusForStateName(@"unheard_of", NO), TGSecretChatStatusUnknown,
			"an unrecognised state is unknown rather than ready");

	return outcome;
}

TGTestOutcome TGSecretChatDerivationTestInfoFromSecretChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSecretChat *ready = [TDSecretChat objectWithJSON:TDFixtureJSON(@"secretChat", @{
		@"id" : @7,
		@"user_id" : @42,
		@"state" : TDFixtureJSON(@"secretChatStateReady", @{}),
		@"is_outbound" : @YES,
		@"key_hash" : @"AAAA",
		@"layer" : @143,
	})];
	NSDictionary *info = TGSecretChatInfoFrom(ready, 99, @"Ann");
	TGTestExpectEqualInteger(&outcome, [info[@"secretChatId"] intValue], 7,
			"the info carries the secret chat id");
	TGTestExpectEqualLongLong(&outcome, [info[@"chatId"] longLongValue], 99,
			"the info carries the chat id it was asked for");
	TGTestExpectTrue(&outcome, [info[@"state"] isEqualToString:@"ready"],
			"the info carries the state name");
	TGTestExpectTrue(&outcome, [info[@"isOutbound"] boolValue],
			"the info carries whether this account started the chat");
	TGTestExpectTrue(&outcome, [info[@"name"] isEqualToString:@"Ann"],
			"the info carries the peer name when one is known");

	NSDictionary *unnamed = TGSecretChatInfoFrom(ready, 99, nil);
	TGTestExpectTrue(&outcome, unnamed != nil && unnamed[@"name"] == nil,
			"the info has no name key when the peer name is unknown");

	TDSecretChat *noState = [TDSecretChat objectWithJSON:TDFixtureJSON(@"secretChat", @{
		@"id" : @7,
		@"user_id" : @42,
		@"is_outbound" : @NO,
		@"key_hash" : @"AAAA",
		@"layer" : @143,
	})];
	TGTestExpectTrue(&outcome, TGSecretChatInfoFrom(noState, 99, @"Ann") == nil,
			"a secret chat without a known state yields no info, so the caller reports an error");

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
