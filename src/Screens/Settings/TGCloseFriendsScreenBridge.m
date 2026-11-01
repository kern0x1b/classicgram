#import "TDUser.h"
#import "TGCloseFriendsScreenBridge.h"
#import "TGCloseFriendsRows.h"
#import "TGCloseFriendsStatus.h"
#import "TGClient+Private.h"

@implementation TGCloseFriendsScreenBridge

- (TDUser *)cachedUser:(long long)elementId {
	return [TGClient shared].userRecordsById[@(elementId)];
}

- (NSString *)captionText {
	NSArray *ids = TGCloseFriendUserIds(self.content.items, self.closeIds);
	return TGCloseFriendsFooterText(self.loadFinished, self.loadFailed, ids.count);
}

@end
