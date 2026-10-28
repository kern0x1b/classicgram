#import "TDError.h"
#import "TGTopicsViewControllerInternal.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Groups.h"

@implementation TGTopicsViewController (Rights)

- (void)loadRights {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] myRightsInChat:self.chatId completion:^(NSDictionary *rights, TDError *error) {
		TGTopicsViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;

		BOOL owner = TGTopicFlag(rights, @"isOwner");
		BOOL manage = owner || TGTopicFlag(rights, @"canManageTopics");
		strongSelf.canManageTopics = manage;
		strongSelf.canPinMessages = owner || TGTopicFlag(rights, @"canPinMessages");
		strongSelf.canDeleteTopics = owner || TGTopicFlag(rights, @"canDeleteMessages");

		if (manage) {
			strongSelf.canCreateTopics = YES;
			strongSelf.rightsLoaded = YES;
			[strongSelf refreshScreen];
			return;
		}

		int64_t myId = [[TGClient shared].me[@"id"] longLongValue];
		[[TGClient shared] permissionsOfUser:myId
									 inGroup:strongSelf.chatId
								  completion:^(NSDictionary *permissions, BOOL isRestricted, NSInteger untilDate, TDError *error) {
									  TGTopicsViewController *innerSelf = weakSelf;
									  if (!innerSelf)
										  return;
									  innerSelf.canCreateTopics = !error && [permissions[@"can_create_topics"] boolValue];
									  innerSelf.rightsLoaded = YES;
									  [innerSelf refreshScreen];
								  }];
	}];
}

- (BOOL)canEditTopic:(NSDictionary *)topic {
	if (self.canManageTopics)
		return YES;
	return TGTopicFlag(topic, @"isOutgoing");
}

- (BOOL)canDeleteTopic:(NSDictionary *)topic {
	if (self.canDeleteTopics)
		return YES;
	return TGTopicFlag(topic, @"isOutgoing");
}

@end
