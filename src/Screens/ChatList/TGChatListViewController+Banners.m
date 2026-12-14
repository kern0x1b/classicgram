#import "TGClient+ChatManagement.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatStore.h"
#import "TGSearchBarPin.h"
#import "TGFriendlyError.h"
#import "TGClient+ChatState.h"
#import "TGChatDerivation.h"
#import "TGChatListViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGClient+Account.h"
#import "TGClient+ChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGStoryDerivation.h"
#import "TGClient+Sessions.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Contacts.h"
#import "TGContactsService.h"
#import "TGFolderService.h"
#import "TGSessionsService.h"
#import "TDLib.h"
#import "TGClient+Network.h"
#import "TGClient+SecretChats.h"
#import "TGAccountManager.h"
#import "TGChatViewController.h"
#import "TGFolderEditorViewController.h"
#import "TGPreferenceFlags.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "TGLaunchTiming.h"
#import <QuartzCore/QuartzCore.h>
#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatListArchiveVisibility.h"
#import "TGFlattenContacts.h"
#import "TGPerfSlow.h"
#import "TGChatIdPickerViewController.h"
#import "TGChatCell.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListViewController+Banners.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (Banners)

- (UIView *)loginBannerWithWidth:(CGFloat)width top:(CGFloat)top {
	TDSession *session = self.unconfirmedSession;
	UIView *banner = [UIView alloc];
	banner = [banner initWithFrame:
			CGRectMake(0, top, width, kLoginBannerHeight)];
	banner.backgroundColor = [UIColor colorWithRed:0xFF / 255.0f green:0xF9 / 255.0f
											  blue:0xD8 / 255.0f
											 alpha:1.0f];

	NSString *device = session.deviceModel;
	NSString *location = session.location;

	UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(10, 7, width - 20, 18)];
	title.backgroundColor = [UIColor clearColor];
	title.font = [UIFont boldSystemFontOfSize:15];
	title.textColor = [UIColor colorWithRed:0x33 / 255.0f green:0x2C / 255.0f
									   blue:0x0A / 255.0f
									  alpha:1.0f];
	title.lineBreakMode = NSLineBreakByTruncatingTail;
	title.text = TGStr_ChatList_SessionReview_PanelTitle();
	[banner addSubview:title];

	UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectMake(10, 25, width - 20, 15)];
	subtitle.backgroundColor = [UIColor clearColor];
	subtitle.font = [UIFont systemFontOfSize:12];
	subtitle.textColor = [UIColor colorWithRed:0x6B / 255.0f green:0x62 / 255.0f
										  blue:0x35 / 255.0f
										 alpha:1.0f];
	subtitle.lineBreakMode = NSLineBreakByTruncatingTail;
	subtitle.text = TGStr_ChatList_SessionReview_PanelText(device, location);
	[banner addSubview:subtitle];

	CGFloat buttonWidth = (int)((width - 30) / 2);
	UIButton *mine = [self bannerButtonWithTitle:TGStr_ChatList_SessionReview_PanelConfirm()
										   frame:CGRectMake(10, 44, buttonWidth, 26)
										  action:@selector(confirmNewLogin)
									 destructive:NO];
	[banner addSubview:mine];
	CGRect notFrame = CGRectMake(width - 10 - buttonWidth, 44, buttonWidth, 26);
	UIButton *not= [self bannerButtonWithTitle:TGStr_ChatList_SessionReview_PanelReject()
										 frame:notFrame
										action:@selector(terminateNewLogin)
								   destructive:YES];
	[banner addSubview:not];

	UIView *hair = [UIView alloc];
	hair = [hair initWithFrame:
			CGRectMake(0, kLoginBannerHeight - 0.5f, width, 0.5f)];
	hair.backgroundColor = [[TGTheme shared] separatorColour];
	[banner addSubview:hair];
	return banner;
}

- (UIButton *)bannerButtonWithTitle:(NSString *)title
							  frame:(CGRect)frame
							 action:(SEL)action
						destructive:(BOOL)destructive {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.frame = frame;
	button.titleLabel.font = [UIFont boldSystemFontOfSize:14];
	[button setTitle:title forState:UIControlStateNormal];
	UIImage *plate = TGSwipePlateImage(destructive, NO);
	UIImage *pressed = TGSwipePlateImage(destructive, YES);
	if (plate) {
		[button setBackgroundImage:plate forState:UIControlStateNormal];
		[button setBackgroundImage:(pressed ?: plate) forState:UIControlStateHighlighted];
	} else {
		button.backgroundColor = destructive
			? [UIColor colorWithRed:0xC4 / 255.0f green:0x2B / 255.0f
							   blue:0x1E / 255.0f
							  alpha:1.0f]
			: [UIColor colorWithRed:0x8E / 255.0f green:0x9C / 255.0f
							   blue:0xAE / 255.0f
							  alpha:1.0f];
		button.layer.cornerRadius = 4;
	}
	UIColor *plain = [UIColor colorWithRed:0x4a / 255.0f
									 green:0x65 / 255.0f
									  blue:0x87 / 255.0f
									 alpha:1.0f];
	[button setTitleColor:(destructive ? [UIColor whiteColor] : plain)
				 forState:UIControlStateNormal];
	[button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
	return button;
}

- (UIView *)folderInviteBannerWithWidth:(CGFloat)width top:(CGFloat)top {
	NSInteger count = self.folderNewChats.count;
	UIView *banner = [UIView alloc];
	banner = [banner initWithFrame:
			CGRectMake(0, top, width, kFolderBannerHeight)];
	banner.backgroundColor = [UIColor colorWithRed:0xE8 / 255.0f green:0xF2 / 255.0f
											  blue:0xFD / 255.0f
											 alpha:1.0f];

	UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(10, 6, width - 20, 18)];
	title.backgroundColor = [UIColor clearColor];
	title.font = [UIFont boldSystemFontOfSize:15];
	title.textColor = [UIColor colorWithRed:0x14 / 255.0f green:0x2C / 255.0f
									   blue:0x4B / 255.0f
									  alpha:1.0f];
	title.lineBreakMode = NSLineBreakByTruncatingTail;
	title.text = TGStr_ChatList_PanelNewChatsAvailable((NSInteger)count);
	[banner addSubview:title];

	CGFloat buttonWidth = (int)((width - 30) / 2);
	UIButton *add = [self bannerButtonWithTitle:TGStr_ChatList_AddChatsToFolder()
										  frame:CGRectMake(10, 28, buttonWidth, 26)
										 action:@selector(addNewFolderChats)
									destructive:NO];
	[banner addSubview:add];
	CGRect skipFrame = CGRectMake(width - 10 - buttonWidth, 28, buttonWidth, 26);
	UIButton *skip = [self bannerButtonWithTitle:TGStr_MemberRequests_Dismiss()
										   frame:skipFrame
										  action:@selector(dismissNewFolderChats)
									 destructive:NO];
	[banner addSubview:skip];

	UIView *hair = [UIView alloc];
	hair = [hair initWithFrame:
			CGRectMake(0, kFolderBannerHeight - 0.5f, width, 0.5f)];
	hair.backgroundColor = [[TGTheme shared] separatorColour];
	[banner addSubview:hair];
	return banner;
}

- (UIView *)birthdayBannerWithWidth:(CGFloat)width top:(CGFloat)top {
	NSArray *users = [self todaysBirthdayUsers];
	NSInteger count = users.count;
	UIView *banner = [UIView alloc];
	banner = [banner initWithFrame:
			CGRectMake(0, top, width, kBirthdayBannerHeight)];
	banner.backgroundColor = [UIColor colorWithRed:0xFF / 255.0f green:0xF3 / 255.0f
											  blue:0xE0 / 255.0f
											 alpha:1.0f];

	UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(10, 6, width - 20, 24)];
	title.backgroundColor = [UIColor clearColor];
	title.font = [UIFont boldSystemFontOfSize:15];
	title.textColor = [UIColor colorWithRed:0x4D / 255.0f green:0x33 / 255.0f
									   blue:0x0A / 255.0f
									  alpha:1.0f];
	title.numberOfLines = 2;
	title.lineBreakMode = NSLineBreakByTruncatingTail;
	BOOL single = (count == 1);
	if (single) {
		int64_t userId = [[users.firstObject objectForKey:@"userId"] longLongValue];
		NSString *name = [TGContactsService nameForUserId:userId];
		title.text = TGStr_ChatList_BirthdaySingleTitle(name);
	} else {
		title.text = TGStr_ChatList_BirthdayMultipleTitle((NSInteger)count);
	}
	[banner addSubview:title];

	CGFloat buttonWidth = (int)((width - 30) / 2);
	if (single) {
		UIButton *open = [self bannerButtonWithTitle:TGStr_Conversation_LinkDialogOpen()
											   frame:CGRectMake(10, 32, buttonWidth, 26)
											  action:@selector(openBirthdayChat)
										 destructive:NO];
		[banner addSubview:open];
	}
	CGRect dismissFrame = single
		? CGRectMake(width - 10 - buttonWidth, 32, buttonWidth, 26)
		: CGRectMake(10, 32, width - 20, 26);
	UIButton *dismiss = [self bannerButtonWithTitle:TGStr_MemberRequests_Dismiss()
											  frame:dismissFrame
											 action:@selector(dismissBirthdayBanner)
										destructive:NO];
	[banner addSubview:dismiss];

	UIView *hair = [UIView alloc];
	hair = [hair initWithFrame:
			CGRectMake(0, kBirthdayBannerHeight - 0.5f, width, 0.5f)];
	hair.backgroundColor = [[TGTheme shared] separatorColour];
	[banner addSubview:hair];
	return banner;
}

@end
