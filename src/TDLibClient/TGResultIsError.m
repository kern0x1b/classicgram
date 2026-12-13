#import "TGResultIsError.h"
#import "TDLib.h"
#import "TDRuntime.h"

BOOL TGResultIsError(NSDictionary *result) {
	if (![result isKindOfClass:NSDictionary.class])
		return YES;
	return [TDTypeNameOf(result) isEqualToString:[TDError tdTypeName]];
}
