#import "TGAuthorizationRoute.h"
#import "TDUpdate.h"
#import "TDAuthorizationState.h"

BOOL TGIsClosedAuthUpdate(NSDictionary *obj) {
	if (TDUpdateKindForTypeName(obj[@"@type"]) != TDUpdateKindUpdateAuthorizationState)
		return NO;
	return TDAuthorizationStateKindForTypeName(obj[@"authorization_state"][@"@type"])
		== TDAuthorizationStateKindAuthorizationStateClosed;
}
