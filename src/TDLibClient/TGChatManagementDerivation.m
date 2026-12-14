#import "TGChatManagementDerivation.h"
#import "TDLib.h"
#import <math.h>

BOOL TGChatMemberIsOwner(TDChatMemberStatus *status) {
	return status && status.kind == TDChatMemberStatusKindChatMemberStatusCreator;
}

BOOL TGChatMemberIsAdministrator(TDChatMemberStatus *status) {
	return TGChatMemberIsOwner(status) ||
		(status && status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator);
}

BOOL TGChatMemberIsMember(TDChatMemberStatus *status) {
	return TGChatMemberIsAdministrator(status) || (status && (status.kind == TDChatMemberStatusKindChatMemberStatusMember || status.kind == TDChatMemberStatusKindChatMemberStatusRestricted));
}

TDChatAdministratorRights *TGChatMemberRights(TDChatMemberStatus *status) {
	if (!status || status.kind != TDChatMemberStatusKindChatMemberStatusAdministrator)
		return nil;
	return ((TDChatMemberStatusAdministrator *)status).rights;
}

TDChatPermissions *TGChatAllPermissions(void) {
	TDChatPermissions *permissions = [[TDChatPermissions alloc] init];
	for (NSInteger flag = 0; flag < TDChatPermissionsFlagCount; flag++)
		permissions = [permissions objectBySettingFlag:(TDChatPermissionsFlag)flag to:YES];
	return permissions;
}

NSInteger TGChatSlowModeSecondsLeft(double seconds) {
	return MAX((NSInteger)0, (NSInteger)ceil(seconds));
}
