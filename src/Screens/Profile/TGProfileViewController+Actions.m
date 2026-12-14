#import "TDLib.h"
#import "TGClient+ChatManagement.h"
#import "TGVCard.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGChatService.h"
#import "TGPrivacyService.h"
#import "TGFriendlyError.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGClient.h"
#import "TGClient+Privacy.h"
#import "TGClient+SecretChats.h"
#import "TGProfileAutoDeleteSubtitle.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGiftPremiumViewController.h"
#import "TGNewContactViewController.h"
#import "TGPreferenceFlags.h"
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
#import "TGSettingsService.h"

@implementation TGProfileViewController (Actions)

- (void)anchorSheetToView:(UIView *)view {
	self.sheetAnchorRect = [view convertRect:view.bounds toView:self.view];
}

- (void)anchorSheetToRowWithIdentifier:(NSString *)identifier {
	self.sheetAnchorRect = [self.tableView convertRect:[self rectForRowWithIdentifier:identifier] toView:self.view];
}

- (void)showMoreMenuFrom:(UIView *)tile {
	NSMutableArray *items = [NSMutableArray array];
	if (self.userId) {
		if (!self.chatId || ![TGContactsService isSecretChat:self.chatId])
			[items addObject:@{@"title" : TGStr_UserInfo_StartSecretChat(), @"icon" : @"privacy", @"action" : @(TGProfileMoreActionStartSecretChat)}];
		else
			[items addObject:@{@"title" : TGStr_Profile_EncryptionKey(), @"icon" : @"privacy", @"action" : @(TGProfileMoreActionEncryptionKey)}];
	}
	if (self.userId && self.contact) {
		[items addObject:@{@"title" : TGStr_Profile_EditContact(), @"icon" : @"privacy", @"action" : @(TGProfileMoreActionEditContact)}];
		[items addObject:@{@"title" : [self setCustomPhotoTitle], @"icon" : @"privacy", @"action" : @(TGProfileMoreActionSetCustomPhoto)}];
		[items addObject:@{@"title" : TGStr_Conversation_ShareMyPhoneNumber(), @"icon" : @"privacy", @"action" : @(TGProfileMoreActionShareMyPhoneNumber)}];
	}
	if (!self.userId && self.chatId)
		[items addObject:@{@"title" : TGStr_Report_Title_Group(), @"icon" : @"privacy", @"action" : @(TGProfileMoreActionReportGroup)}];
	if (!self.userId && self.chatId && self.channelChat)
		[items addObject:@{@"title" : TGStr_Premium_Limit_SimilarChatCount_Title(), @"icon" : @"chat", @"action" : @(TGProfileMoreActionSimilarChannels)}];
	if (self.userId && [TGPreferenceFlags storiesEnabled])
		[items addObject:@{@"title" : TGStr_PeerInfo_PaneStories(), @"icon" : @"chat", @"action" : @(TGProfileMoreActionStories)}];
	if (self.userId && self.recipientAcceptsGifts)
		[items addObject:@{@"title" : TGStr_PeerInfo_Gifts_SendGift(), @"icon" : @"chat", @"action" : @(TGProfileMoreActionSendGift)}];
	if (self.userId && self.recipientAcceptsPremiumGift)
		[items addObject:@{@"title" : TGStr_PeerInfo_GiftPremium(), @"icon" : @"chat", @"action" : @(TGProfileMoreActionGiftPremium)}];
	if (self.userId)
		[items addObject:@{@"title" : TGStr_Profile_ExportVCard(), @"icon" : @"chat", @"action" : @(TGProfileMoreActionExportVCard)}];
	if (self.userId)
		[items addObject:@{@"title" : TGStr_ReportPeer_Report(), @"icon" : @"privacy", @"action" : @(TGProfileMoreActionReportUser)}];
	if (self.chatId)
		[items addObject:@{@"title" : TGStr_UserInfo_ChangeWallpaper(), @"icon" : @"chat", @"action" : @(TGProfileMoreActionChangeWallpaper)}];
	if (self.userId && self.chatId)
		[items addObject:@{@"title" : TGStr_Conversation_Theme(), @"icon" : @"chat", @"action" : @(TGProfileMoreActionTheme)}];
	if (self.chatId && (self.userId || self.canEditChat))
		[items addObject:@{@"title" : [NSString stringWithFormat:@"%@ (%@)",
			TGStr_PeerInfo_AutoremoveMessages(),
			[self autoDeleteMenuSubtitle]], @"icon" : @"delete", @"action" : @(TGProfileMoreActionAutoRemove)}];
	if (self.chatId)
		[items addObject:@{@"title" : (self.translatable ? TGStr_PeerInfo_DisableAutoTranslate() : TGStr_PeerInfo_EnableAutoTranslate()), @"icon" : @"chat", @"action" : @(TGProfileMoreActionAutoTranslate)}];
	if (self.chatId)
		[items addObject:@{@"title" : TGStr_DialogList_ClearHistoryConfirmation(), @"icon" : @"delete", @"action" : @(TGProfileMoreActionClearHistory)}];
	if (self.userId)
		[items addObject:@{@"title" : (self.blocked ? TGStr_Conversation_UnblockUser() : TGStr_Conversation_BlockUser()),
			@"icon" : @"privacy",
			@"destructive" : @YES,
			@"action" : @(TGProfileMoreActionBlockToggle)}];
	if (!items.count)
		return;

	CGPoint where = [tile convertPoint:CGPointMake(tile.bounds.size.width / 2,
										   tile.bounds.size.height)
								toView:self.navigationController.view];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.navigationController.view
				  onChoice:^(NSInteger index, NSString *title) {
					  [weakSelf runMoreAction:title anchor:tile];
				  }];
}

- (void)runMoreAction:(NSString *)title anchor:(UIView *)anchor {
	if ([title isEqualToString:@"Add to contacts"]) {
		if (!self.userId)
			return;
		case TGProfileMoreActionEditContact:
			if (!self.userId)
				return;
			[self pushContactFormEditing:YES];
			return;
		case TGProfileMoreActionShareMyPhoneNumber:
			if (!self.userId)
				return;
			[self confirmShareMyPhoneNumber];
			return;
		case TGProfileMoreActionSetCustomPhoto:
			[self showContactPhotoActions];
			return;
		case TGProfileMoreActionReportGroup:
			self.reportChatId = self.chatId;
			[self reportGroupWithOption:nil text:nil];
			return;
		case TGProfileMoreActionSimilarChannels:
			[self showSimilarChannels];
			return;
		case TGProfileMoreActionReportUser:
			[self reportUser];
			return;
		case TGProfileMoreActionSendGift:
			[self openGiftsPageOpeningCatalogue:YES];
			return;
		case TGProfileMoreActionGiftPremium: {
			if (!self.userId)
				return;
			TGGiftPremiumViewController *gift = [[TGGiftPremiumViewController alloc]
				initWithUserId:self.userId
						  name:self.name];
			[self.navigationController pushViewController:gift animated:YES];
			return;
		}
		case TGProfileMoreActionStartSecretChat:
			[self startSecretChat];
			return;
		case TGProfileMoreActionEncryptionKey:
			[self openSecretChatInfo];
			return;
		case TGProfileMoreActionStories:
			[self openStoriesList];
			return;
		case TGProfileMoreActionShareContact:
			[self pushContactForwardPicker];
			return;
		case TGProfileMoreActionExportVCard:
			[self exportContactVCard];
			return;
		case TGProfileMoreActionChangeWallpaper:
			[self openChatBackground];
			return;
		case TGProfileMoreActionTheme:
			[self openChatTheme];
			return;
		case TGProfileMoreActionAutoRemove:
			[self showAutoDeleteActions];
			return;
		case TGProfileMoreActionAutoTranslate:
			[self toggleChatTranslatable];
			return;
		case TGProfileMoreActionClearHistory:
			[self confirmClearHistory];
			return;
		case TGProfileMoreActionBlockToggle:
			if (!self.userId)
				return;
			[self toggleBlockedState];
			return;
	}

	if ([title isEqualToString:TGStr_UserInfo_StartSecretChat()]) {
		[self startSecretChat];
		return;
	}

	if ([title isEqualToString:TGStr_Profile_EncryptionKey()]) {
		[self openSecretChatInfo];
		return;
	}

	if ([title isEqualToString:TGStr_PeerInfo_PaneStories()]) {
		[self openStoriesList];
		return;
	}

	if ([title isEqualToString:@"Share contact"]) {
		[self pushContactForwardPicker];
		return;
	}

	if ([title isEqualToString:TGStr_Profile_ExportVCard()]) {
		[self exportContactVCard];
		return;
	}

	if ([title isEqualToString:TGStr_UserInfo_ChangeWallpaper()]) {
		[self openChatBackground];
		return;
	}

	if ([title isEqualToString:TGStr_Conversation_Theme()]) {
		[self openChatTheme];
		return;
	}

	if ([title hasPrefix:TGStr_PeerInfo_AutoremoveMessages()]) {
		[self showAutoDeleteActions];
		return;
	}

	if ([title isEqualToString:TGStr_PeerInfo_EnableAutoTranslate()] ||
		[title isEqualToString:TGStr_PeerInfo_DisableAutoTranslate()]) {
		[self toggleChatTranslatable];
		return;
	}

	if ([title isEqualToString:TGStr_DialogList_ClearHistoryConfirmation()]) {
		[self confirmClearHistoryFromView:anchor];
		return;
	}

	if (!self.userId)
		return;
	if (![title isEqualToString:TGStr_Conversation_BlockUser()] && ![title isEqualToString:TGStr_Conversation_UnblockUser()])
		return;
	[self toggleBlockedState];
}

- (void)promptToAddContact {
	[self pushContactFormEditing:NO];
}

- (void)pushContactFormEditing:(BOOL)editing {
	TGNewContactViewController *form = [[TGNewContactViewController alloc] init];
	form.peerUserId = self.userId;
	form.prefillFirstName = self.firstName.length
		? self.firstName
		: (TGProfileText(self.name));
	form.prefillLastName = self.lastName;
	form.prefillPhone = self.phoneNumber;
	form.editingExistingContact = editing;
	form.offersShareException = !editing;
	__weak typeof(self) weakSelf = self;
	form.onDone = ^(BOOL saved, int64_t userId) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (saved && userId) {
			strongSelf.contact = YES;
			[strongSelf loadContactFlags];
			[strongSelf rebuildDetailRows];
		}
		[strongSelf showToast:(saved
							  ? (editing ? TGStr_Toast_ContactUpdated() : TGStr_Toast_ContactAdded())
							  : TGStr_Toast_CouldNotSaveContact())];
	};
	[self.navigationController pushViewController:form animated:YES];
}

- (void)confirmShareMyPhoneNumber {
	NSString *name = TGProfileText(self.name);
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:TGStr_Conversation_ShareMyPhoneNumber()
							 message:TGStr_Conversation_ShareMyPhoneNumberConfirmation(name)
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_Share_Title(), nil];
	confirm.tag = 107;
	[confirm show];
}

- (void)performShareMyPhoneNumber {
	if (!self.userId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGContactsService sharePhoneNumberWithUser:self.userId completion:^(TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf showToast:(error == nil
				? TGStr_Conversation_ShareMyPhoneNumber_StatusSuccess(TGProfileText(strongSelf.name) ?: @"")
				: TGStr_Login_UnknownError())];
	}];
}

- (void)showContactPhotoActions {
	NSMutableArray *titles = [NSMutableArray arrayWithObjects:
		TGStr_Common_ChoosePhoto(),
		TGStr_AvatarEditor_SuggestProfilePhoto(), nil];
	if (self.personalPhoto)
		[titles addObject:TGStr_UserInfo_RemoveCustomPhoto()];
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 84;
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)confirmLeaveGroupFromView:(UIView *)anchor {
	if (self.chatOwner && self.chatId) {
		__weak typeof(self) weakSelf = self;
		[TGProfileService ownerAfterLeavingGroup:self.chatId completion:^(NSString *name, TDError *error) {
			if (error) {
				[weakSelf showToast:TGStr_Login_UnknownError()];
				return;
			}
			[weakSelf presentLeaveGroupConfirmationWithSuccessorName:name fromView:anchor];
		}];
		return;
	}
	[self presentLeaveGroupConfirmationWithSuccessorName:nil fromView:anchor];
}

- (void)presentLeaveGroupConfirmationWithSuccessorName:(NSString *)name fromView:(UIView *)anchor {
	if (!name.length) {
		[self leaveGroupConfirmed];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGActionSheet confirmDestructiveWithTitle:TGStr_LeaveGroup_Text(name)
							  destructiveTitle:TGStr_PeerInfo_AlertLeaveAction()
									fromRect:[anchor convertRect:anchor.bounds toView:self.view]
										inView:self.view
									completion:^{
										[weakSelf leaveGroupConfirmed];
									}
									 cancelled:nil];
}

- (void)exportContactVCard {
	id handle = self.activeUsernames.firstObject;
	NSString *card = TGVCardForContact(self.firstName, self.lastName, self.phoneNumber,
		[handle isKindOfClass:NSString.class] ? handle : nil);
	if (!card.length || !self.view.window)
		return;
	NSString *fileName = TGVCardFileNameForContact(
		self.firstName.length ? self.firstName : self.name, self.lastName);
	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
	if (![card writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:NULL])
		return;
	UIDocumentInteractionController *interaction = [UIDocumentInteractionController
		interactionControllerWithURL:[NSURL fileURLWithPath:path]];
	if (!interaction)
		return;
	self.documentInteraction = interaction;
	if (![interaction presentOpenInMenuFromRect:self.view.bounds inView:self.view animated:YES])
		self.documentInteraction = nil;
}

- (void)pushContactForwardPicker {
	TGForwardPicker *picker = [[TGForwardPicker alloc] init];
	NSString *firstName = self.firstName.length ? self.firstName : self.name;
	NSString *lastName = self.lastName;
	int64_t userId = self.userId;
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(NSArray *chatIds) {
		int64_t targetChatId = [[chatIds firstObject] longLongValue];
		NSString *phone = weakSelf.phoneNumber;
		if (!phone.length) {
			TGAlertView *alert = [TGAlertView alloc];
			alert = [alert initWithTitle:TGStr_Profile_ShareContactButton()
								 message:TGStr_Contacts_CannotShareWithoutPhoneNumber()
								delegate:nil
					   cancelButtonTitle:TGStr_Common_OK()
					   otherButtonTitles:nil];
			[alert show];
			return;
		}
		[TGProfileService sendContactFirstName:firstName
									   lastName:lastName
										  phone:phone
										 userId:userId
										 toChat:targetChatId];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (NSString *)setCustomPhotoTitle {
	return TGStr_UserInfo_SetCustomPhoto(TGProfileText(self.name) ?: @"");
}

- (NSString *)autoDeleteMenuSubtitle {
	NSInteger seconds = self.chatId ? [TGProfileService autoDeleteSecondsForChat:self.chatId] : 0;
	return TGProfileAutoDeleteSubtitleForSeconds(seconds);
}

- (void)showAutoDeleteActions {
	if (self.chatId && [TGContactsService isSecretChat:self.chatId]) {
		[self showSecretAutoDeleteActions];
		return;
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_PeerInfo_AutoremoveMessages()
					  delegate:self
				   otherTitles:@[ TGStr_PrivacySettings_PasscodeOff(),
					   TGStr_Notification_MessageLifetime1d(),
					   TGStr_Notification_MessageLifetime1w(),
					   TGStr_MessageTimer_Months(1) ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 70;
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)showSecretAutoDeleteActions {
	if (!self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSecretChatService secretChatForChatId:self.chatId completion:^(TDSecretChat *secret, TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		BOOL ready = error == nil && secret.state.kind == TDSecretChatStateKindSecretChatStateReady;
		if (!ready) {
			[[[TGAlertView alloc] initWithTitle:nil
										message:TGStr_SecretChat_CannotChangeTimerNow()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		[strongSelf presentSecretAutoDeleteLadder];
	}];
}

- (void)presentSecretAutoDeleteLadder {
	NSArray *ladder = [TGClient autoDeleteLadder];
	NSMutableArray *titles = [NSMutableArray arrayWithCapacity:ladder.count];
	for (NSDictionary *entry in ladder) {
		NSString *title = [entry isKindOfClass:NSDictionary.class] ? entry[@"title"] : nil;
		if ([title isKindOfClass:NSString.class])
			[titles addObject:title];
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_GlobalAutodeleteSettings_SetConfirmTitle()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 106;
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)toggleChatTranslatable {
	if (!self.chatId)
		return;
	BOOL enabled = !self.translatable;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChat:self.chatId translatable:enabled
					completion:^(BOOL ok) {
						if (ok)
							weakSelf.translatable = enabled;
						NSString *changed = enabled ? TGStr_Toast_ChatAutoTranslateOn() : TGStr_Toast_ChatAutoTranslateOff();
						[weakSelf showToast:(ok ? changed : TGStr_Toast_CouldNotChangeAutoTranslation())];
					}];
}

- (void)confirmClearHistoryFromView:(UIView *)anchor {
	BOOL isPrivate = self.chatId && [TGProfileService isChatPrivate:self.chatId];
	BOOL isSecret = self.chatId && [TGContactsService isSecretChat:self.chatId];
	int64_t savedMessagesChatId = [TGSettingsService savedMessagesChatId];
	BOOL isSelfChat = self.chatId && savedMessagesChatId && self.chatId == savedMessagesChatId;
	BOOL offersRevokeChoice = isPrivate && !self.isBot && !isSelfChat;

	if (offersRevokeChoice) {
		NSString *name = TGProfileText(self.name);
		NSInteger cancelIndex;
		UIActionSheet *sheet = [TGActionSheetIndexBuilder
					sheetWithTitle:TGStr_PeerInfo_ClearConfirmationUser(name)
						  delegate:self
					   otherTitles:@[ TGStr_ChatList_DeleteForCurrentUser(),
						   TGStr_ChatList_DeleteForEveryone(name) ]
				  destructiveIndex:1
					   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:NULL
				 cancelButtonIndex:&cancelIndex];
		sheet.tag = 103;
		[sheet tg_showFromRect:[anchor convertRect:anchor.bounds toView:self.view] inView:self.view];
		return;
	}

	NSString *message = isSecret
		? TGStr_PeerInfo_ClearConfirmationSecret()
		: TGStr_PeerInfo_ClearConfirmationGroup();
	__weak typeof(self) weakSelf = self;
	[TGActionSheet confirmDestructiveWithTitle:message
							  destructiveTitle:TGStr_WebSearch_RecentSectionClear()
									fromRect:[anchor convertRect:anchor.bounds toView:self.view]
										inView:self.view
									completion:^{
										[weakSelf clearHistoryConfirmed:NO];
									}
									 cancelled:nil];
}

- (void)toggleBlockedState {
	if (self.blocked) {
		[self confirmUnblockUser];
		return;
	}
	[self confirmBlockUser];
}

- (void)confirmBlockUser {
	NSString *name = TGProfileText(self.name);
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_UserInfo_BlockConfirmationTitle(name)
					  delegate:self
				   otherTitles:@[ TGStr_UserInfo_BlockActionTitle(name) ]
			  destructiveIndex:0
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 101;
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)confirmUnblockUser {
	NSString *name = TGProfileText(self.name);
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:nil
							 message:TGStr_UserInfo_UnblockConfirmation(name)
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_BlockedUsers_Unblock(), nil];
	confirm.tag = 102;
	[confirm show];
}

- (void)applyBlockedState:(BOOL)blocked {
	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setUser:self.userId blocked:blocked completion:^(TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!error) {
			strongSelf.blocked = blocked;
			[strongSelf showToast:(blocked ? TGStr_Toast_UserBlocked() : TGStr_Toast_UserUnblocked())];
		} else {
			[strongSelf showToast:(blocked ? TGStr_Toast_CouldNotBlockUser() : TGStr_Toast_CouldNotUnblockUser())];
		}
		[strongSelf refreshScreen];
	}];
}

- (void)loadContactFlags {
	if (!self.userId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGContactsService userWithUserId:self.userId completion:^(TDUser *user, TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotLoadContact() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
			return;
		}
		BOOL contact = user.isContact || user.isMutualContact;
		NSString *note = nil;
		if (user.isCloseFriend)
			note = TGStr_Profile_ContactCloseFriend();
		else if (user.isMutualContact)
			note = TGStr_Profile_ContactMutualContact();
		else if (user.isSupport)
			note = TGStr_Profile_ContactTelegramSupport();
		strongSelf.contact = contact;
		strongSelf.contactRelation = note;
		strongSelf.isBot = user.type.kind == TDUserTypeKindUserTypeBot;
		strongSelf.restrictionReason = user.restrictionInfo.restrictionReason;
		[strongSelf rebuildDetailRows];
	}];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == 82) {
		if (index == 0)
			[self deleteContactConfirmed];
		return;
	}

	if (sheet.tag == 84) {
		[self handleContactPhotoSheetIndex:index];
		return;
	}

	if (sheet.tag == 85) {
		[self handleReportOptionSheetIndex:index];
		return;
	}

	if (sheet.tag == 87) {
		[self handleChatPhotoSheetIndex:index];
		return;
	}

	if (sheet.tag == 100) {
		[self handleReportPhotoReasonSheetIndex:index];
		return;
	}

	if (sheet.tag == 89) {
		if (index == 0)
			[self convertToBroadcastGroup];
		return;
	}

	if (sheet.tag == 92) {
		[self runInviteLinkAction:[sheet buttonTitleAtIndex:index]];
		return;
	}

	if (sheet.tag == 77) {
		[self pickStoryPhotoFromCamera:(index == 0)];
		return;
	}

	if (sheet.tag == 78) {
		[self handleStoryPrivacySheetIndex:index];
		return;
	}

	if (sheet.tag == 79) {
		[self handleChatHistorySheetIndex:index];
		return;
	}

	if (sheet.tag == 76) {
		[self handleDiscussionSheetIndex:index];
		return;
	}

	if (sheet.tag == 75) {
		[self handleDiscussionCandidateSheetIndex:index];
		return;
	}

	if (sheet.tag == 74) {
		[self applySlowModePresetAtIndex:index];
		return;
	}

	if (sheet.tag == 95) {
		[self applyUnrestrictBoostPresetAtIndex:index];
		return;
	}

	if (sheet.tag == 98) {
		[self applyChannelMainProfileTabAtIndex:index];
		return;
	}

	if (sheet.tag == 101) {
		if (index == 0)
			[self applyBlockedState:YES];
		return;
	}

	if (sheet.tag == 103) {
		if (index == 0)
			[self clearHistoryConfirmed:NO];
		else if (index == 1)
			[self clearHistoryConfirmed:YES];
		return;
	}

	if (sheet.tag == 106) {
		[self applySecretAutoDeletePresetAtIndex:index];
		return;
	}

	if (sheet.tag != 70)
		return;
	[self applyAutoDeletePresetAtIndex:index];
}

- (void)handleContactPhotoSheetIndex:(NSInteger)index {
	if (index == 0 || index == 1) {
		[self pickPersonalPhotoSuggesting:(index == 1)];
		return;
	}
	if (index == 2 && self.personalPhoto)
		[self removePersonalPhoto];
}

- (void)handleReportOptionSheetIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.reportOptions.count)
		return;
	TDReportOption *option = self.reportOptions[index];
	[self reportGroupWithOption:option.identifier text:nil];
}

- (void)handleChatPhotoSheetIndex:(NSInteger)index {
	if (index == 0)
		[self pickChatPhoto];
	else if (index == 1)
		[self removeChatPhoto];
}

- (void)handleStoryPrivacySheetIndex:(NSInteger)index {
	const TGStoryPrivacy values[] = { TGStoryPrivacyEveryone, TGStoryPrivacyContacts, TGStoryPrivacyCloseFriends };
	if (index < 0 || index >= (NSInteger)(sizeof(values) / sizeof(values[0])))
		return;
	self.storyPrivacy = values[index];
	[self askStoryCaption];
}

- (void)handleChatHistorySheetIndex:(NSInteger)index {
	if (index != 0 && index != 1)
		return;
	[self setHistoryAvailableTo:(index == 0)];
}

- (void)handleDiscussionSheetIndex:(NSInteger)index {
	if (index == 0) {
		[self openChatId:self.discussionChatId title:self.discussionTitle];
		return;
	}
	if (index == 1)
		[self linkDiscussionChat:0];
}

- (void)handleDiscussionCandidateSheetIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.discussionCandidates.count)
		return;
	TGDiscussionCandidate *chat = self.discussionCandidates[index];
	if (chat.ineligibility != TGDiscussionIneligibilityNone) {
		[self showToast:[self discussionCandidateIneligibilityToast:chat.ineligibility]];
		return;
	}
	[self linkDiscussionChat:chat.chatId];
}

- (void)applyAutoDeletePresetAtIndex:(NSInteger)index {
	static const NSInteger seconds[4] = {0, 86400, 604800, 2592000};
	if (index < 0 || index > 3)
		return;
	if (!self.chatId)
		return;
	NSArray *durations = @[ TGStr_Notification_MessageLifetime1d(),
		TGStr_Notification_MessageLifetime1w(),
		TGStr_MessageTimer_Months(1) ];
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChat:self.chatId autoDeleteSeconds:seconds[index] completion:^(TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showToast:TGStr_Toast_CouldNotChangeAutoDelete()];
			return;
		}
		if (index == 0) {
			[strongSelf showToast:TGStr_Conversation_AutoremoveOff()];
			return;
		}
		[strongSelf showToast:TGStr_Conversation_AutoremoveChanged(durations[index - 1])];
	}];
}

- (void)applySecretAutoDeletePresetAtIndex:(NSInteger)index {
	NSArray *ladder = [TGClient autoDeleteLadder];
	if (index < 0 || index >= (NSInteger)ladder.count)
		return;
	NSDictionary *entry = ladder[(NSUInteger)index];
	if (![entry isKindOfClass:NSDictionary.class])
		return;
	NSInteger seconds = [entry[@"seconds"] integerValue];
	if (!self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChat:self.chatId autoDeleteSeconds:seconds completion:^(TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:nil
										message:TGStr_SecretChat_TimerCouldNotBeChanged()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		if (seconds <= 0) {
			[strongSelf showToast:TGStr_Notification_MessageLifetimeRemovedOutgoing()];
			return;
		}
		[strongSelf showToast:TGStr_Notification_MessageLifetimeChangedOutgoing([TGClient autoDeleteTitleForSeconds:seconds])];
	}];
}

- (void)runInviteLinkAction:(NSString *)pressed {
	if ([pressed isEqualToString:TGStr_GroupInfo_InviteLink_CopyLink()]) {
		[UIPasteboard generalPasteboard].string = self.primaryInviteLink;
		[self showToast:TGStr_InviteLink_InviteLinkCopiedText()];
		return;
	}
	if ([pressed isEqualToString:TGStr_Profile_WhoJoined()]) {
		[self openLinkJoins];
		return;
	}
	if ([pressed isEqualToString:TGStr_GroupInfo_InviteLink_RevokeLink()] && self.chatAdmin)
		[self replacePrimaryInviteLink];
}

- (void)applySlowModePresetAtIndex:(NSInteger)index {
	NSArray *presets = [TGProfileService slowModePresets];
	if (index < 0 || index >= (NSInteger)presets.count)
		return;
	id preset = presets[index];
	NSInteger seconds = [preset isKindOfClass:[NSNumber class]]
		? [preset integerValue]
		: 0;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setSlowModeDelay:seconds forChat:self.chatId
							completion:^(TDError *error) {
								if (!error) {
									weakSelf.slowModeDelayKnown = YES;
									weakSelf.slowModeDelay = seconds;
									[weakSelf loadManagement];
								}
								[weakSelf showToast:(!error ? TGStr_Toast_SlowModeUpdated() : TGStr_Toast_CouldNotChangeSlowMode())];
							}];
}

- (NSString *)textFromAlert:(UIAlertView *)alert {
	return TGProfileText([alert textFieldAtIndex:0].text);
}

- (void)alertView:(UIAlertView *)alert clickedButtonAtIndex:(NSInteger)index {
	if (alert.tag == 86) {
		if (!self.reportTextOptional && index == alert.cancelButtonIndex)
			return;
		BOOL wantsText = self.reportTextOptional ? (index == 1) : (index != alert.cancelButtonIndex);
		NSString *text = wantsText ? [self textFromAlert:alert] : nil;
		[self reportGroupWithOption:self.reportOptionId text:(text ?: @"")];
		return;
	}
	if (index == alert.cancelButtonIndex)
		return;
	if (alert.tag == 97) {
		[self handleReportPhotoAlert:alert buttonIndex:index];
		return;
	}
	if (alert.tag == 88) {
		[self upgradeToSupergroup];
		return;
	}
	if (alert.tag == 93) {
		[self setForumMode:YES];
		return;
	}
	if (alert.tag == 90 && self.chatId) {
		[self setStickerSetNamed:[self textFromAlert:alert]];
		return;
	}
	if (alert.tag == 91 && self.chatId) {
		NSString *description = [self textFromAlert:alert];
		[self saveChatDescription:(description)];
		return;
	}
	if (alert.tag == 79) {
		[self postStoryWithCaption:[self textFromAlert:alert]];
		return;
	}
	if (alert.tag == 81 && self.userId) {
		[self saveContactNote:[self textFromAlert:alert]];
		return;
	}
	if (alert.tag == 73 && self.chatId) {
		[self renameChatTo:[self textFromAlert:alert]];
		return;
	}
	if (alert.tag == 102 && self.userId) {
		[self applyBlockedState:NO];
		return;
	}
	if (alert.tag == 107) {
		[self performShareMyPhoneNumber];
		return;
	}
}

- (void)clearHistoryConfirmed:(BOOL)revoke {
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGProfileService clearHistoryInChat:chatId revoke:revoke completion:^(TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showToast:TGStr_Toast_CouldNotClearHistory()];
			return;
		}
		strongSelf.photoCount = 0;
		strongSelf.fileCount = 0;
		[strongSelf refreshScreen];
		[strongSelf showToast:TGStr_Undo_ChatCleared()];
	}];
}

- (void)leaveGroupConfirmed {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChat:self.chatId joined:NO completion:^(TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showToast:TGStr_Login_UnknownError()];
			return;
		}
		[strongSelf.navigationController popToRootViewControllerAnimated:YES];
	}];
}

- (void)saveContactNote:(NSString *)note {
	__weak typeof(self) weakSelf = self;
	[TGContactsService setNote:(note ?: @"") forUser:self.userId
					completion:^(TDError *error) {
						if (error == nil) {
							weakSelf.profileNote = note;
							weakSelf.noteLoaded = YES;
							[weakSelf rebuildDetailRows];
						}
						[weakSelf showToast:(error == nil ? TGStr_Toast_NoteSaved() : TGStr_Toast_CouldNotSaveNote())];
					}];
}

- (void)renameChatTo:(NSString *)title {
	if (!title.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setTitle:title forChat:self.chatId completion:^(TDError *error) {
		if (!error) {
			weakSelf.name = title;
			[weakSelf refreshScreen];
			[weakSelf loadManagement];
		}
		[weakSelf showToast:(!error ? TGStr_Toast_NameUpdated() : TGStr_Toast_CouldNotRename())];
	}];
}

@end
