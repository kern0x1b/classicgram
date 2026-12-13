#import "tg_account_storage_tests.h"
#import "TGAccountStorage.h"
#import "TGAccountStorageLocation.h"
#import "TGAccountManager.h"
#import "TGDiskCache.h"

// The client used to read the scope from the account slot and the database directory from the disk
// cache's global scope. The storage layer now answers both for a slot. The paths must be the same,
// or TDLib opens an empty database for an account that has one.
TGTestOutcome TGAccountStorageTestSlotsResolveToTheSameLocationAsBefore(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSInteger slot = 0; slot <= 2; slot++) {
		NSString *oldScope = [TGAccountManager scopeForSlot:slot];
		[TGDiskCache setAccountScope:oldScope];
		NSString *oldDirectory = [TGDiskCache databaseDirectory];

		TGAccountStorageLocation *location = [TGAccountStorage locationForSlot:slot];

		BOOL sameScope = (oldScope == nil) ? (location.scope == nil) : [location.scope isEqualToString:oldScope];
		TGTestExpectTrue(&outcome, sameScope,
			"the account scope for a slot must be the one the client read before");
		TGTestExpectTrue(&outcome, [location.databaseDirectory isEqualToString:oldDirectory],
			"the database directory for a slot must be the one the client opened before");
	}

	[TGDiskCache setAccountScope:nil];
	return outcome;
}
