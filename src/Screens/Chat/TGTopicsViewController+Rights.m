#import "TDError.h"
#import "TDLib.h"
#import "TGTopicsViewControllerInternal.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Groups.h"
#import "TGGroupService.h"
#import "TGChatManagementDerivation.h"
#import "TGChatService.h"
#import "TGSettingsService.h"

@implementation TGTopicsViewController (Rights)

- (void)loadRights {
	__weak typeof(self) weakSelf = self;
	[TGChatService myRightsInChat:self.chatId completion:^(TDChatMemberStatus *status, TDError *error) {
		TGTopicsViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;

		BOOL owner = TGChatMemberIsOwner(status);
		TDChatAdministratorRights *rights = TGChatMemberRights(status);
		BOOL manage = owner || rights.canManageTopics;
		strongSelf.canManageTopics = manage;
		strongSelf.canPinMessages = owner || rights.canPinMessages;
		strongSelf.canDeleteTopics = owner || rights.canDeleteMessages;

		if (manage) {
			strongSelf.canCreateTopics = YES;
			strongSelf.rightsLoaded = YES;
			[strongSelf refreshScreen];
			return;
		}

		int64_t myId = [[TGSettingsService me][@"id"] longLongValue];
		[TGGroupService permissionsOfUser:myId
									 inGroup:strongSelf.chatId
								  completion:^(TDChatPermissions *permissions, BOOL isRestricted, NSInteger untilDate, TDError *error) {
									  TGTopicsViewController *innerSelf = weakSelf;
									  if (!innerSelf)
										  return;
									  innerSelf.canCreateTopics = !error && [[permissions flagDictionary][@"can_create_topics"] boolValue];
									  innerSelf.rightsLoaded = YES;
									  [innerSelf refreshScreen];
								  }];
	}];
}

- (BOOL)canEditTopic:(TDForumTopic *)topic {
	if (self.canManageTopics)
		return YES;
	return topic.info.isOutgoing;
}

- (BOOL)canDeleteTopic:(TDForumTopic *)topic {
	if (self.canDeleteTopics)
		return YES;
	return topic.info.isOutgoing;
}

@end
