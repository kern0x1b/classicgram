#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (ManagementLoading)

- (void)refreshDerivedManagementRights;
- (void)loadManagement;
- (void)loadChannelExtras;
- (void)loadManagementFlags;
- (void)loadBoostSummary;
- (void)loadChannelSignatures;
- (void)loadDiscussionGroupLink;
- (void)loadAdministrationSummary;

@end
