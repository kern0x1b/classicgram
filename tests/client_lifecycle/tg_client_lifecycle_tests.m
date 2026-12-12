#import "tg_client_lifecycle_tests.h"
#import "TGClientLifecycle.h"

TGTestOutcome TGClientLifecycleTestKeyObtainedSendsParameters(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTdlibParametersAction action = TGTdlibParametersActionForKeyError(TGDatabaseEncryptionKeyErrorNone);

	TGTestExpectEqualInteger(&outcome, action, TGTdlibParametersActionSend,
		"a database key that was obtained must send the parameters to TDLib");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestKeyNotPersistedFailsWithoutSending(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTdlibParametersAction action =
		TGTdlibParametersActionForKeyError(TGDatabaseEncryptionKeyErrorKeychainNotPersisting);

	TGTestExpectEqualInteger(&outcome, action, TGTdlibParametersActionFailKey,
		"a key the keychain did not keep must leave the parameters unsent, so the loading screen can offer a retry");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestWrongKeyFailsWithoutSending(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTdlibParametersAction action = TGTdlibParametersActionForKeyError(TGDatabaseEncryptionKeyErrorWrongKey);

	TGTestExpectEqualInteger(&outcome, action, TGTdlibParametersActionFailKey,
		"a rejected key must never send the parameters with that key");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestUnexpectedCloseRestarts(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGShouldRestartAfterClose(YES, NO, NO),
		"TDLib closing on its own outside a suspend must create the instance again");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestCloseDuringSuspendDoesNotRestart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGShouldRestartAfterClose(YES, YES, NO),
		"the close a suspend asked for must park the client, not restart it");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestCloseWhileSuspendedDoesNotRestart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGShouldRestartAfterClose(YES, NO, YES),
		"an instance already parked for the background must not be restarted by a late close");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestCloseNotByTDLibDoesNotRestart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGShouldRestartAfterClose(NO, NO, NO),
		"a receive loop that ends without a close from TDLib (a forced close) must not restart anything");

	return outcome;
}

static int TGClientLifecycleTestInstanceA = 0;
static int TGClientLifecycleTestInstanceB = 0;

TGTestOutcome TGClientLifecycleTestSpawnWithoutLoopIsImmediate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGReceiveLoopState state = {NULL, NO};

	TGReceiveLoopSpawn decision = TGReceiveLoopRequestSpawn(&state);

	TGTestExpectEqualInteger(&outcome, decision, TGReceiveLoopSpawnNow,
		"with no receive loop running, a new instance is created straight away");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestSpawnWhileLoopRunningIsDeferred(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGReceiveLoopState state = {NULL, NO};
	TGReceiveLoopDidStart(&state, &TGClientLifecycleTestInstanceA);

	TGReceiveLoopSpawn decision = TGReceiveLoopRequestSpawn(&state);

	TGTestExpectEqualInteger(&outcome, decision, TGReceiveLoopSpawnDefer,
		"a second instance must not be created on the database while the first receive loop still runs");
	TGTestExpectTrue(&outcome, state.spawnDeferred, "the deferred spawn is remembered");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestDeferredSpawnRunsWhenLoopEnds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGReceiveLoopState state = {NULL, NO};
	TGReceiveLoopDidStart(&state, &TGClientLifecycleTestInstanceA);
	TGReceiveLoopRequestSpawn(&state);

	BOOL mayRunNow = TGReceiveLoopDidEnd(&state, &TGClientLifecycleTestInstanceA);

	TGTestExpectTrue(&outcome, mayRunNow, "the deferred spawn runs once the old receive loop has ended");
	TGTestExpectTrue(&outcome, state.loopClient == NULL, "no receive loop owns the database after it ended");
	TGTestExpectEqualInteger(&outcome, TGReceiveLoopRequestSpawn(&state), TGReceiveLoopSpawnNow,
		"after the old loop ended, the next spawn is immediate");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestStaleLoopEndDoesNotClearCurrentOwner(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGReceiveLoopState state = {NULL, NO};
	TGReceiveLoopDidStart(&state, &TGClientLifecycleTestInstanceB);

	BOOL mayRunNow = TGReceiveLoopDidEnd(&state, &TGClientLifecycleTestInstanceA);

	TGTestExpectTrue(&outcome, !mayRunNow, "a loop that is not the owner must not release a deferred spawn");
	TGTestExpectTrue(&outcome, state.loopClient == (void *)&TGClientLifecycleTestInstanceB,
		"the current owner keeps the receive loop when a stale loop ends");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestLockedTransitionsMatchPlainOnes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGReceiveLoopState state = {NULL, NO};
	NSObject *owner = [NSObject new];

	TGReceiveLoopDidStartLocked(&state, &TGClientLifecycleTestInstanceA, owner);
	TGTestExpectEqualInteger(&outcome, TGReceiveLoopRequestSpawnLocked(&state, owner), TGReceiveLoopSpawnDefer,
		"the locked spawn request defers while the loop is alive, as the plain one does");
	TGTestExpectTrue(&outcome, TGReceiveLoopDidEndLocked(&state, &TGClientLifecycleTestInstanceA, owner),
		"the locked end releases the deferred spawn");
	TGTestExpectEqualInteger(&outcome, TGReceiveLoopRequestSpawnLocked(&state, owner), TGReceiveLoopSpawnNow,
		"after the locked end, the next spawn is immediate");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestClosedAfterLogoutShowsLogin(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGClosedAuthActionFor(NO, YES), TGClosedAuthActionShowLogin,
		"a close that followed the app's logout shows the login screen");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestClosedWithoutLogoutKeepsScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGClosedAuthActionFor(NO, NO), TGClosedAuthActionKeepUI,
		"a close TDLib made on its own must not show the login screen to a signed-in user");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestClosedDuringSuspendIsIgnored(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGClosedAuthActionFor(YES, NO), TGClosedAuthActionIgnore,
		"a close the suspend asked for changes no screen");
	TGTestExpectEqualInteger(&outcome, TGClosedAuthActionFor(YES, YES), TGClosedAuthActionIgnore,
		"a suspend wins over a logout flag");

	return outcome;
}

TGTestOutcome TGClientLifecycleTestLoopEndWithoutDeferredSpawnRunsNothing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGReceiveLoopState state = {NULL, NO};
	TGReceiveLoopDidStart(&state, &TGClientLifecycleTestInstanceA);

	BOOL mayRunNow = TGReceiveLoopDidEnd(&state, &TGClientLifecycleTestInstanceA);

	TGTestExpectTrue(&outcome, !mayRunNow, "a loop that ends with no spawn waiting starts nothing");

	return outcome;
}
