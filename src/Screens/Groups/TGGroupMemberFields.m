#import "TGGroupMemberFields.h"
#import "TGGroupMemberRow.h"
#import "TGMembersStatusText.h"
#import "TGStrings.h"

NSString *TGGroupMemberName(NSString *name) {
	return name.length ? name : TGStr_Contacts_UnknownName();
}

NSString *TGGroupMemberSubtitle(TGGroupMemberRow *member) {
	return TGMembersStatusText(member);
}

NSString *TGGroupMemberRole(TGGroupMemberRow *member) {
	return TGMembersRoleText(member);
}

static BOOL TGGroupMemberIsChat(TGGroupMemberRow *member) {
	return member.isChat;
}

BOOL TGGroupMemberIsRetry(TGGroupMemberRow *member) {
	return member.kind == TGGroupMemberRowKindRetry;
}

BOOL TGGroupMemberIsEmpty(TGGroupMemberRow *member) {
	return member.kind == TGGroupMemberRowKindEmpty;
}

NSString *TGGroupMemberEmptyText(NSString *value) {
	return value ?: @"";
}

BOOL TGGroupMemberOnline(TGGroupMemberRow *member) {
	return !TGGroupMemberIsRetry(member) && !TGGroupMemberIsChat(member) && TGMembersStatusIsOnline(member);
}

BOOL TGGroupMemberOffline(TGGroupMemberRow *member) {
	return !TGGroupMemberIsRetry(member) && !TGGroupMemberIsChat(member) && !TGMembersStatusIsOnline(member);
}

BOOL TGGroupMemberChatOnline(TGGroupMemberRow *member) {
	return !TGGroupMemberIsRetry(member) && TGGroupMemberIsChat(member) && TGMembersStatusIsOnline(member);
}

BOOL TGGroupMemberChatOffline(TGGroupMemberRow *member) {
	return !TGGroupMemberIsRetry(member) && TGGroupMemberIsChat(member) && !TGMembersStatusIsOnline(member);
}
