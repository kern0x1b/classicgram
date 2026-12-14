#import "TGMembersStatusText.h"
#import "TDLib.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGMembersString(NSDictionary *m, NSString *key) {
	id value = [m objectForKey:key];
	return [value isKindOfClass:NSString.class] ? value : nil;
}

NSString *TGMembersShortDate(NSTimeInterval seconds) {
	return [TGDateUtils stringForShortDate:(int)seconds];
}

NSString *TGMembersStatusText(TGGroupMemberRow *member) {
	if (member.status == TGGroupMemberStatusBanned) {
		if (member.untilDate > 0)
			return TGStr_GroupMembers_StatusBannedUntil(TGMembersShortDate(member.untilDate));
		return TGStr_GroupMembers_StatusRemoved();
	}
	if (member.status == TGGroupMemberStatusRestricted) {
		if (member.untilDate > 0)
			return TGStr_GroupMembers_StatusRestrictedUntil(TGMembersShortDate(member.untilDate));
		return TGStr_GroupMembers_StatusRestricted();
	}
	if (member.status == TGGroupMemberStatusMember && member.untilDate > 0)
		return TGStr_GroupMembers_StatusMemberUntil(TGMembersShortDate(member.untilDate));

	if (member.presenceText.length)
		return member.presenceText;

	if (member.status == TGGroupMemberStatusCreator)
		return TGStr_GroupInfo_LabelOwner();
	if (member.status == TGGroupMemberStatusAdministrator)
		return TGStr_GroupInfo_LabelAdmin();
	if (member.status == TGGroupMemberStatusLeft)
		return TGStr_GroupMembers_StatusLeft();
	return TGStr_GroupMembers_StatusMember();
}

NSString *TGMembersRoleText(TGGroupMemberRow *member) {
	if (member.status == TGGroupMemberStatusBanned || member.status == TGGroupMemberStatusRestricted)
		return nil;

	if (member.customTitle.length)
		return member.customTitle;
	if (member.status == TGGroupMemberStatusCreator)
		return TGStr_GroupInfo_LabelOwner();
	if (member.status == TGGroupMemberStatusAdministrator)
		return TGStr_GroupInfo_LabelAdmin();
	return nil;
}

BOOL TGMembersStatusIsOnline(TGGroupMemberRow *member) {
	if (member.status == TGGroupMemberStatusBanned || member.status == TGGroupMemberStatusRestricted)
		return NO;
	if (!member.presenceText.length)
		return NO;
	return member.presenceIsOnline;
}
