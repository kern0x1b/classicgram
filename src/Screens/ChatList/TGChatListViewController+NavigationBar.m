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
#import "TGChatListViewController+NavigationBar.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (NavigationBar)

- (void)installComposeButton {
	UIButton *compose = [UIButton buttonWithType:UIButtonTypeCustom];
	[TGIcons styleHeaderButton:compose];
	[compose setImage:[UIImage imageNamed:@"ComposeMessageIcon"] forState:UIControlStateNormal];
	compose.accessibilityLabel = TGStr_VoiceOver_Navigation_Compose();
	compose.frame = CGRectMake(0, 0, 30, 30);
	[compose addTarget:self action:@selector(composeTapped:) forControlEvents:UIControlEventTouchUpInside];
	self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:compose];
}

- (void)updateEditingChrome {
	if (self.multiSelecting)
		return;
	BOOL editing = self.tableView.editing;
	UIButton *button = [TGIcons headerButtonWithTitle:(editing ? TGStr_Common_Done() : TGStr_Common_Edit())
												 bold:editing
											   target:self
											   action:@selector(editTapped)];
	[button addGestureRecognizer:[[UILongPressGestureRecognizer alloc]
									 initWithTarget:self
											 action:@selector(editHeld:)]];
	UIBarButtonItem *item = [[UIBarButtonItem alloc] initWithCustomView:button];

	if ([self isPushedList]) {
		self.navigationItem.hidesBackButton = YES;
		self.navigationItem.leftBarButtonItem = [TGIcons
			backBarButtonItemWithTitle:[self backTitle]
								target:self
								action:@selector(backTapped)];
		self.navigationItem.rightBarButtonItem = item;
		return;
	}

	self.navigationItem.leftBarButtonItem = item;
	self.navigationItem.rightBarButtonItem.customView.alpha = editing ? 0.0f : 1.0f;
}

- (BOOL)isPushedList {
	UINavigationController *nav = self.navigationController;
	return nav != nil && [nav.viewControllers firstObject] != self;
}

- (NSString *)backTitle {
	return TGStr_DialogList_Title();
}

- (void)backTapped {
	[self closeOpenSwipeCellAnimated:NO];
	[self.navigationController popViewControllerAnimated:YES];
}

- (void)editTapped {
	[self closeOpenSwipeCellAnimated:NO];
	BOOL turningEditingOff = self.tableView.editing;
	[self.tableView setEditing:!self.tableView.editing animated:YES];
	[self refreshScreen];
	[self updateEditingChrome];
	if (turningEditingOff)
		[self endInteractiveMoveIfNeeded];
}

- (void)editHeld:(UILongPressGestureRecognizer *)hold {
	if (hold.state != UIGestureRecognizerStateBegan)
		return;
	[self anchorSheetToView:hold.view];
	[self actionsTapped];
}

- (void)endInteractiveMoveIfNeeded {
	if (!self.interactiveMoveInProgress)
		return;
	self.interactiveMoveInProgress = NO;
	BOOL reloadWasPending = self.reloadPendingAfterInteractiveMove;
	self.reloadPendingAfterInteractiveMove = NO;
	if (reloadWasPending)
		[self reload];
}

- (NSString *)defaultTitle {
	if (self.showsArchive)
		return TGStr_ChatListFolder_CategoryArchived();
	if (self.folderId != 0) {
		for (id entry in [self folderList]) {
			NSDictionary *f = TGReplyDictionary(entry);
			if ([f[@"id"] integerValue] == self.folderId)
				return TGReplyString(f[@"title"]) ?: TGStr_DialogList_SearchSectionMessages();
		}
	}
	return TGStr_DialogList_SearchSectionMessages();
}

- (UIView *)titleStatusView {
	if (!self.titleStatusContainer) {
		self.titleStatusContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 30)];
		self.titleStatusContainer.clipsToBounds = NO;

		self.titleStatusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		self.titleStatusLabel.backgroundColor = [UIColor clearColor];
		self.titleStatusLabel.font = [UIFont boldSystemFontOfSize:15];
		self.titleStatusLabel.textColor = [UIColor whiteColor];
		self.titleStatusLabel.shadowColor = [UIColor
			colorWithRed:0x41 / 255.0f
				   green:0x5a / 255.0f
					blue:0x7e / 255.0f
				   alpha:1.0f];
		self.titleStatusLabel.shadowOffset = CGSizeMake(0, -1);
		[self.titleStatusContainer addSubview:self.titleStatusLabel];

		self.titleStatusIndicator = [[UIActivityIndicatorView alloc]
			initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhite];
		[self.titleStatusContainer addSubview:self.titleStatusIndicator];
	}

	self.titleStatusLabel.text = self.connectionText;
	[self.titleStatusLabel sizeToFit];
	CGRect holder = self.titleStatusContainer.bounds;
	CGRect label = self.titleStatusLabel.frame;
	CGRect spinner = self.titleStatusIndicator.frame;
	label.origin = CGPointMake((int)((holder.size.width - label.size.width + spinner.size.width + 5) / 2),
		(int)((holder.size.height - label.size.height) / 2) - 1);
	self.titleStatusLabel.frame = label;
	self.titleStatusIndicator.frame = CGRectMake(label.origin.x - spinner.size.width - 5,
		label.origin.y + 3, spinner.size.width, spinner.size.height);
	[self.titleStatusIndicator startAnimating];
	return self.titleStatusContainer;
}

- (void)applyTitleView {
	self.title = [self defaultTitle];
	if (self.connectionText.length) {
		self.navigationItem.titleView = [self titleStatusView];
		return;
	}
	if (self.titleStatusIndicator)
		[self.titleStatusIndicator stopAnimating];
	if (![self usesFolderChooser]) {
		self.navigationItem.titleView = nil;
		self.titleLabelView = nil;
		return;
	}

	NSString *text = [self defaultTitle];
	UIFont *font = [UIFont boldSystemFontOfSize:20];
	CGFloat textWidth = MIN(180, (int)[text sizeWithFont:font].width);
	UIImage *caret = TGTitleCaretImage();
	CGFloat width = textWidth + 6 + caret.size.width;

	UIControl *holder = [[UIControl alloc] initWithFrame:CGRectMake(0, 0, width, 40)];
	self.titleLabelView = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, textWidth, 40)];
	self.titleLabelView.backgroundColor = [UIColor clearColor];
	self.titleLabelView.font = font;
	self.titleLabelView.textColor = [UIColor whiteColor];
	self.titleLabelView.shadowColor = [UIColor colorWithWhite:0 alpha:0.4f];
	self.titleLabelView.shadowOffset = CGSizeMake(0, -1);
	self.titleLabelView.textAlignment = NSTextAlignmentCenter;
	self.titleLabelView.text = text;
	[holder addSubview:self.titleLabelView];

	UIImageView *arrow = [[UIImageView alloc] initWithImage:caret];
	arrow.frame = CGRectMake(textWidth + 6, (int)((40 - caret.size.height) / 2) + 1,
		caret.size.width, caret.size.height);
	[holder addSubview:arrow];

	self.titleLabelView.userInteractionEnabled = NO;
	arrow.userInteractionEnabled = NO;
	[holder addTarget:self action:@selector(foldersTapped:)
		forControlEvents:UIControlEventTouchUpInside];
	self.navigationItem.titleView = holder;
}

@end
