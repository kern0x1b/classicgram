#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGListBackground.h"
#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGroupCallViewController.h"
#import "TGChatBackgroundViewController.h"
#import "TGChatThemeViewController.h"
#import "TGGroupMembersViewController.h"
#import "TGInviteLinksViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGStoriesViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGImageRender.h"
#import "TGProfileViewControllerDirectMessagesCategories.h"

@implementation TGProfileViewController (Toast)

- (void)showToast:(NSString *)text {
	if (!text.length || !self.isViewLoaded)
		return;
	UIView *host = self.navigationController.view ?: self.view;
	UILabel *toast = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 200, 34)];
	toast.center = CGPointMake(host.bounds.size.width / 2,
		host.bounds.size.height - 70);
	toast.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
	toast.text = text;
	toast.textAlignment = NSTextAlignmentCenter;
	toast.font = [UIFont systemFontOfSize:14];
	toast.textColor = [UIColor whiteColor];
	toast.backgroundColor = [UIColor colorWithWhite:0 alpha:0.75f];
	toast.layer.cornerRadius = 6;
	toast.clipsToBounds = YES;
	[host addSubview:toast];
	[UIView animateWithDuration:0.3 delay:1.0 options:0
		animations:^{ toast.alpha = 0; }
		completion:^(BOOL done) { [toast removeFromSuperview]; }];
}

@end
