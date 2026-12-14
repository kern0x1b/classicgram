#import "TGAuthorizationRoute.h"
#import "TDLib.h"
#import "TDObject+Decode.h"
#import "TDRuntime.h"

BOOL TGIsClosedAuthUpdate(NSDictionary *obj) {
	if (TDUpdateKindForTypeName(TDTypeNameOf(obj)) != TDUpdateKindUpdateAuthorizationState)
		return NO;
	TDUpdateAuthorizationState *update = [TDUpdateAuthorizationState decodeJSON:obj source:TGDecodeSourceUpdate];
	return update.authorizationState.kind == TDAuthorizationStateKindAuthorizationStateClosed;
}
