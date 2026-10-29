#import "TDUser.h"
#import "TDError.h"
#import "TGContactsViewControllerInternal.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGNewContactViewController.h"
#import "TGNewGroupMembersViewController.h"
#import "TGProfileViewController.h"
#import "TGContactsService.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import <AddressBook/AddressBook.h>

@implementation TGContactsViewController (Chrome)

- (BOOL)showsSortBarItem {
	return !self.pickerMode && !self.phonebookAccessOverlay;
}

- (void)refreshScreen {
	[super refreshScreen];
	[self applyAddBarItem];
}

- (void)applyAddBarItem {
	if (!self.addBarItem)
		[self buildAddBarItem];
	self.navigationItem.rightBarButtonItem = [self showsSortBarItem] ? self.addBarItem : nil;
}

- (void)buildAddBarItem {
	UIButton *add = [UIButton buttonWithType:UIButtonTypeCustom];
	[TGIcons styleHeaderButton:add];
	[add addTarget:self action:@selector(addContactTapped) forControlEvents:UIControlEventTouchUpInside];
	add.frame = CGRectMake(0, 0, 30, 30);
	UILabel *plus = [[UILabel alloc] initWithFrame:CGRectOffset(add.bounds, 0, -2)];
	plus.text = @"+";
	plus.textColor = [UIColor whiteColor];
	plus.textAlignment = NSTextAlignmentCenter;
	plus.backgroundColor = [UIColor clearColor];
	plus.font = [UIFont boldSystemFontOfSize:18];
	plus.userInteractionEnabled = NO;
	UIImage *addIcon = [UIImage imageNamed:@"AddIcon"];
	if (addIcon) {
		plus.hidden = YES;
		[add setImage:addIcon forState:UIControlStateNormal];
		add.frame = CGRectMake(0, 0, MAX(35.0f, addIcon.size.width + 12), 30);
	}
	[add addSubview:plus];
	self.addBarItem = [[UIBarButtonItem alloc] initWithCustomView:add];
}

- (void)loadContactSortMode {
	id stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGContactsSortByLastSeenKey];
	self.sortByLastSeen = stored ? [stored boolValue] : YES;
}

- (void)presentSortSheet {
	NSString *nameTitle = TGStr_Contacts_SortByName();
	NSString *lastSeenTitle = TGStr_Contacts_SortByPresence();
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Contacts_SortBy()
					  delegate:self
				   otherTitles:@[ self.sortByLastSeen ? nameTitle : [@"✓ " stringByAppendingString:nameTitle],
					   self.sortByLastSeen ? [@"✓ " stringByAppendingString:lastSeenTitle] : lastSeenTitle ]
				  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 5;
	[self presentSheet:sheet];
}

- (void)handleSortSheetAtIndex:(NSInteger)index {
	if (index != 0 && index != 1)
		return;
	BOOL byLastSeen = (index == 1);
	[[NSUserDefaults standardUserDefaults] setBool:byLastSeen
											forKey:TGContactsSortByLastSeenKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
	if (byLastSeen == self.sortByLastSeen)
		return;
	self.sortByLastSeen = byLastSeen;
	[self refreshTable];
	if (self.tableView.numberOfSections > 0)
		[self.tableView setContentOffset:CGPointMake(0, -self.tableView.contentInset.top)
								animated:NO];
}

- (void)newGroupTapped {
	TGNewGroupMembersViewController *vc = [[TGNewGroupMembersViewController alloc] init];
	vc.contacts = self.users;
	[self.navigationController pushViewController:vc animated:YES];
}

- (void)addContactTapped {
	ABAuthorizationStatus status = ABAddressBookGetAuthorizationStatus();
	if (status == kABAuthorizationStatusDenied || status == kABAuthorizationStatusRestricted) {
		[[[UIAlertView alloc] initWithTitle:TGStr_AccessDenied_Title()
									message:TGStr_AccessDenied_Contacts()
								   delegate:nil
						  cancelButtonTitle:TGStr_Common_OK()
						  otherButtonTitles:nil] show];
		return;
	}
	if (status == kABAuthorizationStatusNotDetermined) {
		ABAddressBookRef book = ABAddressBookCreateWithOptions(NULL, NULL);
		if (book) {
			__weak typeof(self) weakSelf = self;
			ABAddressBookRequestAccessWithCompletion(book, ^(bool granted, CFErrorRef error) {
				CFRelease(book);
				dispatch_async(dispatch_get_main_queue(), ^{
					if (granted)
						[weakSelf presentNewContactScreen];
				});
			});
			return;
		}
	}
	[self presentNewContactScreen];
}

- (void)openProfileForUserId:(int64_t)userId {
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *name = @"";
		for (TDUser *u in strongSelf.users) {
			if (u.identifier == userId) {
				name = TGContactName(u);
				break;
			}
		}
		TGProfileViewController *vc = [[TGProfileViewController alloc]
			initWithChatId:chatId
					userId:userId
					 title:name];
		[strongSelf openTarget:vc];
	}];
}

- (void)presentNewContactScreen {
	TGNewContactViewController *vc = [[TGNewContactViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	vc.onDone = ^(BOOL saved, int64_t userId) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf reloadContacts];
		if (!saved) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotSaveContact()
							seconds:2
						   onCommit:nil];
			return;
		}
		if (userId) {
			[strongSelf openProfileForUserId:userId];
			return;
		}
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_ContactAdded()
						seconds:2
					   onCommit:nil];
	};
	UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
	[self presentModalViewController:nav animated:YES];
}

@end
