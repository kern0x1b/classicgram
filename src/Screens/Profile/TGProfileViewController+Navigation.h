#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (Navigation)

- (void)pushUsernamesInto:(UINavigationController *)navigation;

- (void)pushGroupMembersInto:(UINavigationController *)navigation
				 adminsFirst:(BOOL)adminsFirst;

- (void)pushInviteLinksInto:(UINavigationController *)navigation;

- (void)pushGroupCallInto:(UINavigationController *)navigation;

- (void)pushChatEventsInto:(UINavigationController *)navigation;

- (void)pushStatisticsInto:(UINavigationController *)navigation;

- (void)pushBoostsInto:(UINavigationController *)navigation;

- (void)pushPermissionsInto:(UINavigationController *)navigation;

- (void)openStoriesList;

- (void)openSecretChatInfo;

- (void)openChatBackground;

- (void)openChatTheme;

- (void)startSecretChat;

- (void)openCommonGroups;

@end
