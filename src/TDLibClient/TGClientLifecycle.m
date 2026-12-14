#import "TGClientLifecycle.h"

TGTdlibParametersAction TGTdlibParametersActionForKeyError(TGDatabaseEncryptionKeyError keyError) {
	return keyError == TGDatabaseEncryptionKeyErrorNone ? TGTdlibParametersActionSend : TGTdlibParametersActionFailKey;
}

BOOL TGShouldRestartAfterClose(BOOL closedByTDLib, BOOL suspending, BOOL suspended) {
	return closedByTDLib && !suspending && !suspended;
}

TGReceiveLoopSpawn TGReceiveLoopRequestSpawn(TGReceiveLoopState *state) {
	if (state->loopClient) {
		state->spawnDeferred = YES;
		return TGReceiveLoopSpawnDefer;
	}
	return TGReceiveLoopSpawnNow;
}

void TGReceiveLoopDidStart(TGReceiveLoopState *state, void *client) {
	state->loopClient = client;
}

BOOL TGReceiveLoopDidEnd(TGReceiveLoopState *state, void *client) {
	if (!client || state->loopClient != client)
		return NO;
	BOOL deferred = state->spawnDeferred;
	state->loopClient = NULL;
	state->spawnDeferred = NO;
	return deferred;
}

TGReceiveLoopSpawn TGReceiveLoopRequestSpawnLocked(TGReceiveLoopState *state, id owner) {
	@synchronized (owner) {
		return TGReceiveLoopRequestSpawn(state);
	}
}

void TGReceiveLoopDidStartLocked(TGReceiveLoopState *state, void *client, id owner) {
	@synchronized (owner) {
		TGReceiveLoopDidStart(state, client);
	}
}

BOOL TGReceiveLoopDidEndLocked(TGReceiveLoopState *state, void *client, id owner) {
	@synchronized (owner) {
		return TGReceiveLoopDidEnd(state, client);
	}
}

TGClosedAuthAction TGClosedAuthActionFor(BOOL suspending, BOOL followsLoggingOut) {
	if (suspending)
		return TGClosedAuthActionIgnore;
	return followsLoggingOut ? TGClosedAuthActionShowLogin : TGClosedAuthActionKeepUI;
}
