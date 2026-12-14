#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGGroupManageAction) {
	TGGroupManageActionAddMembers,
	TGGroupManageActionDefaultPermissions,
	TGGroupManageActionPublicLink,
	TGGroupManageActionUpgrade,
};

typedef NS_ENUM(NSInteger, TGGroupMemberAction) {
	TGGroupMemberActionPromote,
	TGGroupMemberActionEditRights,
	TGGroupMemberActionEditRestrictions,
	TGGroupMemberActionDismiss,
	TGGroupMemberActionTransferOwnership,
	TGGroupMemberActionRestrict,
	TGGroupMemberActionUnrestrict,
	TGGroupMemberActionUnban,
	TGGroupMemberActionBan,
	TGGroupMemberActionDeleteMessages,
	TGGroupMemberActionRemove,
};
