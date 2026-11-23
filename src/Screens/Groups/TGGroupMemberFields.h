#import <Foundation/Foundation.h>

long long TGGroupMemberAvatarId(id value);
NSString *TGGroupMemberName(NSString *name);
NSString *TGGroupMemberSubtitle(NSDictionary *member);
NSString *TGGroupMemberRole(NSDictionary *member);
BOOL TGGroupMemberOnline(NSDictionary *member);
BOOL TGGroupMemberOffline(NSDictionary *member);
BOOL TGGroupMemberChatOnline(NSDictionary *member);
BOOL TGGroupMemberChatOffline(NSDictionary *member);
BOOL TGGroupMemberIsRetry(NSDictionary *member);
BOOL TGGroupMemberIsEmpty(NSDictionary *member);
NSString *TGGroupMemberEmptyText(NSString *value);
