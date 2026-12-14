#import <Foundation/Foundation.h>

#import "TGDatabaseEncryptionKey.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGTdlibParametersAction) {
	TGTdlibParametersActionSend,
	TGTdlibParametersActionFailKey,
};

FOUNDATION_EXPORT TGTdlibParametersAction TGTdlibParametersActionForKeyError(TGDatabaseEncryptionKeyError keyError);

FOUNDATION_EXPORT BOOL TGShouldRestartAfterClose(BOOL closedByTDLib, BOOL suspending, BOOL suspended);

typedef struct {
	void *_Nullable loopClient;
	BOOL spawnDeferred;
} TGReceiveLoopState;

typedef NS_ENUM(NSInteger, TGReceiveLoopSpawn) {
	TGReceiveLoopSpawnNow,
	TGReceiveLoopSpawnDefer,
};

FOUNDATION_EXPORT TGReceiveLoopSpawn TGReceiveLoopRequestSpawn(TGReceiveLoopState *state);
FOUNDATION_EXPORT void TGReceiveLoopDidStart(TGReceiveLoopState *state, void *client);
FOUNDATION_EXPORT BOOL TGReceiveLoopDidEnd(TGReceiveLoopState *state, void *client);

FOUNDATION_EXPORT TGReceiveLoopSpawn TGReceiveLoopRequestSpawnLocked(TGReceiveLoopState *state, id owner);
FOUNDATION_EXPORT void TGReceiveLoopDidStartLocked(TGReceiveLoopState *state, void *client, id owner);
FOUNDATION_EXPORT BOOL TGReceiveLoopDidEndLocked(TGReceiveLoopState *state, void *client, id owner);

typedef NS_ENUM(NSInteger, TGClosedAuthAction) {
	TGClosedAuthActionIgnore,
	TGClosedAuthActionKeepUI,
	TGClosedAuthActionShowLogin,
};

FOUNDATION_EXPORT TGClosedAuthAction TGClosedAuthActionFor(BOOL suspending, BOOL followsLoggingOut);

NS_ASSUME_NONNULL_END
