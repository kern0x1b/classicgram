#import "TGAuthorizationRoute.h"
#import "TDLib.h"

BOOL TGIsClosedAuthUpdate(NSDictionary *obj) {
	if (TDUpdateKindForTypeName(obj[@"@type"]) != TDUpdateKindUpdateAuthorizationState)
		return NO;
	return TDAuthorizationStateKindForTypeName(obj[@"authorization_state"][@"@type"])
		== TDAuthorizationStateKindAuthorizationStateClosed;
}
