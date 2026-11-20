#import "TGGroupMemberFields.h"
#import "TGMembersStatusText.h"
#import "TGStrings.h"

long long TGGroupMemberAvatarId(id value) {
	return [value isKindOfClass:NSNumber.class] ? [value longLongValue] : 0;
}

NSString *TGGroupMemberName(NSString *name) {
	return name.length ? name : TGStr_Contacts_UnknownName();
}

NSString *TGGroupMemberSubtitle(NSDictionary *member) {
	return TGMembersStatusText(member);
}

NSString *TGGroupMemberRole(NSDictionary *member) {
	return TGMembersRoleText(member);
}

static BOOL TGGroupMemberIsChat(NSDictionary *member) {
	return [[member objectForKey:@"isChat"] boolValue];
}

BOOL TGGroupMemberIsRetry(NSDictionary *member) {
	return [[member objectForKey:@"retry"] boolValue];
}

BOOL TGGroupMemberIsEmpty(NSDictionary *member) {
	return [[member objectForKey:@"empty"] boolValue];
}

NSString *TGGroupMemberEmptyText(NSString *value) {
	return value ?: @"";
}

BOOL TGGroupMemberOnline(NSDictionary *member) {
	return !TGGroupMemberIsRetry(member) && !TGGroupMemberIsChat(member) && TGMembersStatusIsOnline(member);
}

BOOL TGGroupMemberOffline(NSDictionary *member) {
	return !TGGroupMemberIsRetry(member) && !TGGroupMemberIsChat(member) && !TGMembersStatusIsOnline(member);
}

BOOL TGGroupMemberChatOnline(NSDictionary *member) {
	return !TGGroupMemberIsRetry(member) && TGGroupMemberIsChat(member) && TGMembersStatusIsOnline(member);
}

BOOL TGGroupMemberChatOffline(NSDictionary *member) {
	return !TGGroupMemberIsRetry(member) && TGGroupMemberIsChat(member) && !TGMembersStatusIsOnline(member);
}
