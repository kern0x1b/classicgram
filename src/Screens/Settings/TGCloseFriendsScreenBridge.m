#import "TGCloseFriendsScreenBridge.h"
#import "TGCloseFriendsRows.h"
#import "TGCloseFriendsStatus.h"
#import "TGContactsService.h"

@implementation TGCloseFriendsScreenBridge

- (void)callContacts:(void (^)(NSArray *, TDError *))completion {
	[TGContactsService contactsWithCompletion:completion];
}

- (NSString *)captionText {
	NSArray *ids = TGCloseFriendUserIds(self.content.items, self.closeIds);
	return TGCloseFriendsFooterText(self.loadFinished, self.loadFailed, ids.count);
}

@end
