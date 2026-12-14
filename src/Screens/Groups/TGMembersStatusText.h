#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import "TGGroupMemberRow.h"

NSString *TGMembersString(NSDictionary *m, NSString *key);
NSString *TGMembersShortDate(NSTimeInterval seconds);
NSString *TGMembersStatusText(TGGroupMemberRow *member);
NSString *TGMembersRoleText(TGGroupMemberRow *member);
BOOL TGMembersStatusIsOnline(TGGroupMemberRow *member);
