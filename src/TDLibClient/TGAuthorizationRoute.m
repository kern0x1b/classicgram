#import "TGAuthorizationRoute.h"
#import "TDLib.h"
#import "TDRuntime.h"

BOOL TGIsClosedAuthUpdate(NSDictionary *obj) {
	if (TDUpdateKindForTypeName(TDTypeNameOf(obj)) != TDUpdateKindUpdateAuthorizationState)
		return NO;
	return TDAuthorizationStateKindForTypeName(TDTypeNameOf(obj[@"authorization_state"]))
		== TDAuthorizationStateKindAuthorizationStateClosed;
}
