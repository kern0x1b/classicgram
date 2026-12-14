#import "TDError.h"
#import "TDUser.h"
#import "TDUsernames.h"
#import "TGContactsViewController.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGContactsViewControllerInternal.h"
#import "TGFlatActionCell.h"
#import "TGContactRowCell.h"
#import "TGInviteFriendsViewController.h"
#import "TGSecretChatViewController.h"
#import "TGChatViewController.h"
#import "TDChat.h"
#import "TGGroupService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGSecretChatViewController.h"
#import "TDLib.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGImageDecode.h"
#import "TGNewContactViewController.h"
#import "RootViewController.h"
#import "UIView+SafeTint.h"
#import "TGEmoji.h"
#import <QuartzCore/QuartzCore.h>
#import <AddressBook/AddressBook.h>
#import <dlfcn.h>
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGSnackbar.h"

@implementation TGContactsViewController (Actions)

- (void)openTarget:(UIViewController *)target {
	if (!target)
		return;
	if (!self.pickerMode && TGContactsShowInDetailPane(self, target))
		return;
	[self.navigationController pushViewController:target animated:YES];
}

- (void)showActionsForUser:(TDUser *)u {
	self.actionUser = u;
	self.actionBirthdate = nil;
	self.actionUserDetails = nil;
	self.actionSheetShown = NO;
	self.actionBirthdateReady = NO;
	self.actionUserDetailsReady = NO;

	NSNumber *userId = @(u.identifier);
	id cached = self.birthdays[userId];
	if (cached) {
		if ([cached isKindOfClass:TDBirthdate.class])
			self.actionBirthdate = [self birthdayTextFrom:cached];
		self.actionBirthdateReady = YES;
	}
	TDUser *cachedUser = self.contactUsers[userId];
	if (cachedUser) {
		self.actionUserDetails = cachedUser;
		self.actionUserDetailsReady = YES;
	}
	if (self.actionBirthdateReady && self.actionUserDetailsReady) {
		[self showContactActions];
		return;
	}

	[self requestActionDetailsForUser:u userId:userId];
}

- (void)requestActionDetailsForUser:(TDUser *)u userId:(NSNumber *)userId {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(showContactActions)
											   object:nil];
	[self performSelector:@selector(showContactActions) withObject:nil afterDelay:0.4f];
	__weak typeof(self) weakSelf = self;
	if (!self.actionBirthdateReady) {
		[TGContactsService birthdateForUser:u.identifier
								 completion:^(TDBirthdate *birthdate, TDError *error) {
									 TGContactsViewController *strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 if (userId)
										 strongSelf.birthdays[userId] = birthdate
											 ? birthdate
											 : (id)[NSNull null];
									 if (strongSelf.actionUser != u)
										 return;
									 NSString *text = birthdate
										 ? [strongSelf birthdayTextFrom:birthdate]
										 : nil;
									 if (text.length)
										 strongSelf.actionBirthdate = text;
									 strongSelf.actionBirthdateReady = YES;
									 [strongSelf showContactActionsWhenReady];
								 }];
	}
	if (!self.actionUserDetailsReady) {
		[TGContactsService userWithUserId:u.identifier completion:^(TDUser *user, TDError *error) {
			TGContactsViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error != nil) {
				[[[TGAlertView alloc] initWithTitle:TGStr_Contacts_Error_CouldNotLoadContact()
									 message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
								   delegate:nil
						  cancelButtonTitle:TGStr_Common_OK()
						  otherButtonTitles:nil] show];
				return;
			}
			if (userId)
				strongSelf.contactUsers[userId] = user;
			if (strongSelf.actionUser != u)
				return;
			strongSelf.actionUserDetails = user;
			strongSelf.actionUserDetailsReady = YES;
			[strongSelf showContactActionsWhenReady];
		}];
	}
}

- (void)showContactActionsWhenReady {
	if (self.actionBirthdateReady && self.actionUserDetailsReady)
		[self showContactActions];
}

- (void)showContactActions {
	TDUser *u = self.actionUser;
	if (!u || self.actionSheetShown)
		return;
	self.actionSheetShown = YES;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(showContactActions)
											   object:nil];
	NSMutableString *title = [NSMutableString stringWithString:TGContactName(u)];
	NSString *username = u.usernames.activeUsernames.firstObject;
	if (username.length)
		[title appendFormat:@"\n@%@", username];
	NSString *phone = u.phoneNumber;
	if (phone.length)
		[title appendFormat:@"\n+%@", phone];
	if (self.actionBirthdate.length)
		[title appendFormat:@"\n%@", TGStr_UserInfo_BirthdayFormat(self.actionBirthdate)];
	BOOL mutual = self.actionUserDetails.isMutualContact;
	if (self.actionUserDetails.isSupport)
		[title appendFormat:@"\n%@", TGStr_Profile_ContactTelegramSupport()];
	else if (mutual)
		[title appendFormat:@"\n%@", TGStr_Profile_ContactMutualContact()];

	NSMutableArray *keys = [NSMutableArray array];
	NSMutableArray *otherTitles = [NSMutableArray array];
	[otherTitles addObject:TGStr_UserInfo_SendMessage()];
	[keys addObject:@"message"];
	[otherTitles addObject:TGStr_UserInfo_StartSecretChat()];
	[keys addObject:@"secret"];
	if (!mutual) {
		[otherTitles addObject:TGStr_Conversation_ShareMyPhoneNumber()];
		[keys addObject:@"sharePhone"];
	}
	if (!self.actionBirthdate.length) {
		[otherTitles addObject:TGStr_UserInfo_SuggestBirthdate()];
		[keys addObject:@"suggestBirthday"];
	}
	NSInteger deleteIndex = (NSInteger)otherTitles.count;
	[otherTitles addObject:TGStr_UserInfo_DeleteContact()];
	[keys addObject:@"delete"];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:title
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:deleteIndex
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	self.actionKeys = keys;
	sheet.tag = 2;
	[self presentSheet:sheet forUserRow:u];
}

- (void)startSecretChatWithUser:(TDUser *)u {
	NSString *name = TGContactName(u);
	__weak typeof(self) weakSelf = self;
	[TGSecretChatService
		createSecretChatWithUser:u.identifier
					  completion:^(TDChat *chat, TDSecretChat *secret, TDError *error) {
						  TGContactsViewController *strongSelf = weakSelf;
						  if (!strongSelf)
							  return;
						  if (error != nil) {
							  TGAlertView *alert = [[TGAlertView alloc]
									  initWithTitle:TGStr_Contacts_Error_CouldNotStartSecretChat()
											message:TGStr_Profile_CreateEncryptedChatError()
										   delegate:nil
								  cancelButtonTitle:TGStr_Common_OK()
								  otherButtonTitles:nil];
							  [alert show];
							  return;
						  }
						  TGSecretChatViewController *vc = [[TGSecretChatViewController alloc] init];
						  vc.chatId = chat.identifier;
						  vc.secretChatId = secret.identifier;
						  vc.userId = u.identifier;
						  vc.peerName = name;
						  [strongSelf openTarget:vc];
					  }];
}

- (void)confirmSharePhoneWithUser:(TDUser *)u {
	self.phoneShareUser = u;
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_Conversation_ShareMyPhoneNumber()
				  message:TGStr_Conversation_ShareMyPhoneNumberConfirmation(TGContactName(u))
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Share_Title(), nil];
	alert.tag = 12;
	[alert show];
}

- (void)newChannelTapped {
	if (self.creatingChannel)
		return;
	UIAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_Compose_NewChannel()
						 message:TGStr_Channel_TitlePlaceholder()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Create(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	alert.tag = 13;
	[alert show];
}

- (void)createChannelWithTitle:(NSString *)title {
	if (self.creatingChannel)
		return;
	self.creatingChannel = YES;
	__weak typeof(self) weakSelf = self;
	[TGGroupService createSupergroupWithTitle:title
									  isForum:NO
									isChannel:YES
								  description:@""
								   completion:^(TDChat *chat, TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.creatingChannel = NO;
		if (error != nil || chat == nil) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Contacts_Error_CouldNotCreateChannel()
										message:TGStr_Channel_CreateFailed()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		TGChatViewController *vc = [[TGChatViewController alloc] init];
		vc.chatId = chat.identifier;
		vc.chatTitle = title;
		[strongSelf openTarget:vc];
	}];
}

- (void)handleContactSheetAtIndex:(NSInteger)index {
	TDUser *u = self.actionUser;
	self.actionUser = nil;
	if (!u || index < 0 || index >= (NSInteger)self.actionKeys.count)
		return;
	NSString *key = self.actionKeys[(NSUInteger)index];
	if ([key isEqualToString:@"message"])
		[self openContactUser:u];
	else if ([key isEqualToString:@"secret"])
		[self startSecretChatWithUser:u];
	else if ([key isEqualToString:@"sharePhone"])
		[self confirmSharePhoneWithUser:u];
	else if ([key isEqualToString:@"suggestBirthday"])
		[self showBirthdayPickerForUser:u];
	else if ([key isEqualToString:@"delete"])
		[self confirmDeleteContact:u];
}

- (void)confirmDeleteContact:(TDUser *)u {
	self.pendingDeleteUser = u;
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:@[ TGStr_UserInfo_DeleteContact() ]
			  destructiveIndex:0
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = 7;
	[self presentSheet:sheet forUserRow:u];
}

- (void)presentSheet:(UIActionSheet *)sheet forUserRow:(TDUser *)u {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[self presentSheet:sheet];
		return;
	}
	CGRect anchor = [self rectForUserRow:u];
	if (CGRectIsNull(anchor))
		return;
	[sheet showFromRect:anchor inView:self.tableView animated:YES];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;
	if (sheet.tag == 2) {
		[self handleContactSheetAtIndex:index];
		return;
	}
	if (sheet.tag == 4) {
		[self handleLinkSheetAtIndex:index];
		return;
	}
	if (sheet.tag == 5) {
		[self handleSortSheetAtIndex:index];
		return;
	}
	if (sheet.tag == 7) {
		TDUser *u = self.pendingDeleteUser;
		self.pendingDeleteUser = nil;
		if (u)
			[self deleteContact:u];
	}
}

- (NSString *)tokenFromLink:(NSString *)link {
	NSString *text = [link stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	NSRange marker = [text rangeOfString:@"contact/"];
	if (marker.length)
		return [text substringFromIndex:marker.location + marker.length];
	NSRange slash = [text rangeOfString:@"/" options:NSBackwardsSearch];
	if (slash.length && slash.location + 1 < text.length)
		return [text substringFromIndex:slash.location + 1];
	return text;
}

- (void)lookUpContactToken:(NSString *)token {
	if (!token.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGContactsService userForToken:token completion:^(TDUser *user, TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!user.identifier) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Contacts_Error_FolderLinkExpired()
										message:TGStr_Chat_ErrorFolderLinkExpired()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		TGNewContactViewController *form = [[TGNewContactViewController alloc] init];
		form.peerUserId = user.identifier;
		form.prefillFirstName = user.firstName;
		form.prefillLastName = user.lastName;
		form.prefillPhone = user.phoneNumber;
		form.editingExistingContact = NO;
		form.offersShareException = YES;
		form.onDone = ^(BOOL saved, int64_t resolvedUserId) {
			TGContactsViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			(void)resolvedUserId;
			[innerSelf reloadContacts];
			if (saved) {
				[TGSnackbar showInView:innerSelf.view text:TGStr_Toast_ContactAdded() seconds:2 onCommit:nil];
			} else {
				[[[TGAlertView alloc] initWithTitle:TGStr_Contacts_Error_CouldNotSaveContact()
											 message:nil
										   delegate:nil
								  cancelButtonTitle:TGStr_Common_OK()
								  otherButtonTitles:nil] show];
			}
		};
		[strongSelf openTarget:form];
	}];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)index {
	if (alertView.tag == 10) {
		if (index == alertView.cancelButtonIndex)
			return;
		[self lookUpContactToken:[self tokenFromLink:[alertView textFieldAtIndex:0].text]];
		return;
	}
	if (alertView.tag == 13) {
		if (index == alertView.cancelButtonIndex)
			return;
		NSString *title = [[alertView textFieldAtIndex:0].text
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (!title.length)
			return;
		[self createChannelWithTitle:title];
		return;
	}
	if (alertView.tag == 12) {
		TDUser *u = self.phoneShareUser;
		self.phoneShareUser = nil;
		if (index == alertView.cancelButtonIndex || !u)
			return;
		__weak typeof(self) weakSelf = self;
		[TGContactsService sharePhoneNumberWithUser:u.identifier completion:^(TDError *error) {
			typeof(self) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			TGAlertView *alert = [[TGAlertView alloc]
					initWithTitle:(error == nil ? TGStr_Contacts_PhoneNumberShared() : TGStr_Contacts_Error_CouldNotSharePhone())
						  message:(error == nil
									  ? TGStr_Conversation_ShareMyPhoneNumber_StatusSuccess(TGContactName(u))
									  : TGStr_Login_UnknownError())
						 delegate:nil
				cancelButtonTitle:TGStr_Common_OK()
				otherButtonTitles:nil];
			[alert show];
			if (error != nil)
				return;
			[strongSelf.contactUsers removeObjectForKey:@(u.identifier)];
		}];
		return;
	}
}

- (void)deleteContact:(TDUser *)u {
	NSNumber *userId = @(u.identifier);

	NSArray *previous = self.users;
	NSMutableArray *remaining = [NSMutableArray array];
	for (TDUser *other in previous)
		if (other.identifier != userId.longLongValue)
			[remaining addObject:other];
	self.users = remaining;
	[self refreshTable];

	__weak typeof(self) weakSelf = self;
	[TGContactsService removeContacts:@[ userId ] completion:^(TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.users = previous;
			[strongSelf refreshTable];
			[[[TGAlertView alloc] initWithTitle:TGStr_Contacts_Error_CouldNotDeleteContact()
										 message:nil
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		[strongSelf.closeFriendIds removeObject:@(userId.longLongValue)];
	}];
}

@end
