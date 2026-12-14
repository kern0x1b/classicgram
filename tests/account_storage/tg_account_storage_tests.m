#import "tg_account_storage_tests.h"
#import "TGAccountStorage.h"
#import "TGAccountStorageLocation.h"
#import "TGAccountManager.h"
#import "TGDiskCache.h"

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
