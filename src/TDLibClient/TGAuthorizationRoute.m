#import "TGAuthorizationRoute.h"
#import "TDLib.h"
#import "TDObject+Decode.h"
#import "TDRuntime.h"

BOOL TGIsClosedAuthUpdate(NSDictionary *obj) {
	if (!TDObjectIsOfClass(obj, TDUpdateAuthorizationState.class))
		return NO;
	TDUpdateAuthorizationState *update = [TDUpdateAuthorizationState decodeJSON:obj source:TGDecodeSourceUpdate];
	return update.authorizationState.kind == TDAuthorizationStateKindAuthorizationStateClosed;
}
