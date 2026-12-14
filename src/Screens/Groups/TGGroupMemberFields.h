#import <Foundation/Foundation.h>

@class TGGroupMemberRow;

NSString *TGGroupMemberName(NSString *name);
NSString *TGGroupMemberSubtitle(TGGroupMemberRow *member);
NSString *TGGroupMemberRole(TGGroupMemberRow *member);
BOOL TGGroupMemberOnline(TGGroupMemberRow *member);
BOOL TGGroupMemberOffline(TGGroupMemberRow *member);
BOOL TGGroupMemberChatOnline(TGGroupMemberRow *member);
BOOL TGGroupMemberChatOffline(TGGroupMemberRow *member);
BOOL TGGroupMemberIsRetry(TGGroupMemberRow *member);
BOOL TGGroupMemberIsEmpty(TGGroupMemberRow *member);
NSString *TGGroupMemberEmptyText(NSString *value);
