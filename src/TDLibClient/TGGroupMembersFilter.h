#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGGroupMembersFilter) {
	TGGroupMembersFilterRecent,
	TGGroupMembersFilterMembers,
	TGGroupMembersFilterAdministrators,
	TGGroupMembersFilterRestricted,
	TGGroupMembersFilterBanned,
};
