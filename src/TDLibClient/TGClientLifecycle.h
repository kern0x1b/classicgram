#import <Foundation/Foundation.h>

#import "TGDatabaseEncryptionKey.h"

NS_ASSUME_NONNULL_BEGIN

// The decisions behind TGClient's TDLib lifecycle, kept free of UIKit and of the client's state so the host
// tests run them as they are. TGClient asks these questions and does what the answers say.

// What sendTdlibParameters does with the database key it obtained. TDLib waits for its parameters at
// authorizationStateWaitTdlibParameters: a key that could not be obtained must leave them unsent, so the
// loading screen can offer a retry instead of waiting forever.
typedef NS_ENUM(NSInteger, TGTdlibParametersAction) {
	TGTdlibParametersActionSend,
	TGTdlibParametersActionFailKey,
};

FOUNDATION_EXPORT TGTdlibParametersAction TGTdlibParametersActionForKeyError(TGDatabaseEncryptionKeyError keyError);

// Whether an instance that TDLib closed on its own is created again. A close requested by a suspend or by an
// account switch is not: the client is parked, or is being replaced by the caller that asked for the close.
FOUNDATION_EXPORT BOOL TGShouldRestartAfterClose(BOOL closedByTDLib, BOOL suspending, BOOL suspended);

// Ownership of the receive loop. Each TDLib instance has one loop that owns it; a new instance may not be
// created on the same database while the previous loop is still running, so a spawn requested in that window
// waits for the loop to end.
typedef struct {
	void *_Nullable loopClient; // the instance whose receive loop has not ended yet, NULL when none
	BOOL spawnDeferred;         // a spawn was requested while loopClient was alive
} TGReceiveLoopState;

typedef NS_ENUM(NSInteger, TGReceiveLoopSpawn) {
	TGReceiveLoopSpawnNow,
	TGReceiveLoopSpawnDefer,
};

FOUNDATION_EXPORT TGReceiveLoopSpawn TGReceiveLoopRequestSpawn(TGReceiveLoopState *state);
FOUNDATION_EXPORT void TGReceiveLoopDidStart(TGReceiveLoopState *state, void *client);
// Returns YES when a spawn was deferred and may run now. A loop that is not the current owner changes nothing.
FOUNDATION_EXPORT BOOL TGReceiveLoopDidEnd(TGReceiveLoopState *state, void *client);

// The same transitions under @synchronized(owner). start is called from a background queue and the receive loop
// ends on its own thread, so the state is read and written from both; the owner's lock makes each transition whole.
FOUNDATION_EXPORT TGReceiveLoopSpawn TGReceiveLoopRequestSpawnLocked(TGReceiveLoopState *state, id owner);
FOUNDATION_EXPORT void TGReceiveLoopDidStartLocked(TGReceiveLoopState *state, void *client, id owner);
FOUNDATION_EXPORT BOOL TGReceiveLoopDidEndLocked(TGReceiveLoopState *state, void *client, id owner);

// What handling authorizationStateClosed does with the UI. A close a suspend asked for changes nothing. A close that
// followed the app's own logout (authorizationStateLoggingOut on the same instance) shows the login screen. Any other
// close is one TDLib made on its own: the loading or main screen stays, and the instance created again reports the
// real state.
typedef NS_ENUM(NSInteger, TGClosedAuthAction) {
	TGClosedAuthActionIgnore,
	TGClosedAuthActionKeepUI,
	TGClosedAuthActionShowLogin,
};

FOUNDATION_EXPORT TGClosedAuthAction TGClosedAuthActionFor(BOOL suspending, BOOL followsLoggingOut);

NS_ASSUME_NONNULL_END
