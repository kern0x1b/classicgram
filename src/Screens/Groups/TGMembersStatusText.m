#import "TGMembersStatusText.h"
#import "TDLib.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGMembersString(NSDictionary *m, NSString *key) {
	id value = [m objectForKey:key];
	return [value isKindOfClass:NSString.class] ? value : nil;
}

NSInteger TGMembersInteger(NSDictionary *m, NSString *key) {
	id value = [m objectForKey:key];
	if ([value isKindOfClass:NSNumber.class])
		return [value integerValue];
	if ([value isKindOfClass:NSString.class])
		return [value integerValue];
	return 0;
}

NSString *TGMembersShortDate(NSTimeInterval seconds) {
	return [TGDateUtils stringForShortDate:(int)seconds];
}

NSString *TGMembersStatusText(NSDictionary *member) {
	TDChatMemberStatusKind status = TGMembersInteger(member, @"status");

	if (status == TDChatMemberStatusKindChatMemberStatusBanned) {
		NSInteger until = TGMembersInteger(member, @"untilDate");
		if (until > 0)
			return TGStr_GroupMembers_StatusBannedUntil(TGMembersShortDate(until));
		return TGStr_GroupMembers_StatusRemoved();
	}
	if (status == TDChatMemberStatusKindChatMemberStatusRestricted) {
		NSInteger until = TGMembersInteger(member, @"untilDate");
		if (until > 0)
			return TGStr_GroupMembers_StatusRestrictedUntil(TGMembersShortDate(until));
		return TGStr_GroupMembers_StatusRestricted();
	}

	if (status == TDChatMemberStatusKindChatMemberStatusMember) {
		NSInteger until = TGMembersInteger(member, @"untilDate");
		if (until > 0)
			return TGStr_GroupMembers_StatusMemberUntil(TGMembersShortDate(until));
	}

	NSString *presence = TGMembersString(member, @"presenceText");
	if (presence.length)
		return presence;

	switch (status) {
		case TDChatMemberStatusKindChatMemberStatusCreator:
			return TGStr_GroupInfo_LabelOwner();
		case TDChatMemberStatusKindChatMemberStatusAdministrator:
			return TGStr_GroupInfo_LabelAdmin();
		case TDChatMemberStatusKindChatMemberStatusLeft:
		case TDChatMemberStatusKindUnknown:
			return TGStr_GroupMembers_StatusLeft();
		case TDChatMemberStatusKindChatMemberStatusMember:
		case TDChatMemberStatusKindChatMemberStatusRestricted:
		case TDChatMemberStatusKindChatMemberStatusBanned:
			return TGStr_GroupMembers_StatusMember();
	}
	return TGStr_GroupMembers_StatusMember();
}

NSString *TGMembersRoleText(NSDictionary *member) {
	TDChatMemberStatusKind status = TGMembersInteger(member, @"status");
	if (status == TDChatMemberStatusKindChatMemberStatusBanned || status == TDChatMemberStatusKindChatMemberStatusRestricted)
		return nil;

	NSString *customTitle = TGMembersString(member, @"customTitle");
	if (customTitle.length)
		return customTitle;
	switch (status) {
		case TDChatMemberStatusKindChatMemberStatusCreator:
			return TGStr_GroupInfo_LabelOwner();
		case TDChatMemberStatusKindChatMemberStatusAdministrator:
			return TGStr_GroupInfo_LabelAdmin();
		case TDChatMemberStatusKindChatMemberStatusMember:
		case TDChatMemberStatusKindChatMemberStatusRestricted:
		case TDChatMemberStatusKindChatMemberStatusLeft:
		case TDChatMemberStatusKindChatMemberStatusBanned:
		case TDChatMemberStatusKindUnknown:
			return nil;
	}
	return nil;
}

BOOL TGMembersStatusIsOnline(NSDictionary *member) {
	TDChatMemberStatusKind status = TGMembersInteger(member, @"status");
	if (status == TDChatMemberStatusKindChatMemberStatusBanned || status == TDChatMemberStatusKindChatMemberStatusRestricted)
		return NO;
	if (![TGMembersString(member, @"presenceText") length])
		return NO;
	return [[member objectForKey:@"presenceIsOnline"] boolValue];
}

int64_t TGMembersUserId(NSDictionary *m) {
	id value = [m objectForKey:@"id"];
	return [value isKindOfClass:NSNumber.class] ? [value longLongValue] : 0;
}
