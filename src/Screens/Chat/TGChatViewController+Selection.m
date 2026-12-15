#import "TGAlertView.h"
#import "TDError.h"
#import "TGMessageLayoutBuilder.h"
#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGProfileService.h"
#import "TGNotificationCatalog.h"
#import "TGClient+UpdateHandling.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGClient+ChatState.h"
#import "TGSelectionActionAvailability.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGFileDownloadService.h"
#import "TGMessageService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "TGSnackbar.h"
#import <AssetsLibrary/AssetsLibrary.h>
#import "TGClient+SecretChats.h"
#import "TGMessageInfoViewController.h"
#import "UIImage+WebP.h"
#import "TGMessageService.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Storage.h"
#import "TGMessageRowCell.h"
#import "TGAutosaveDecision.h"
#import "TGImageRender.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"

@implementation TGChatViewController (Selection)

#pragma mark - selection

- (void)configureSelectionForCell:(TGMessageRowCell *)cell atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	BOOL nonForwardable = [m.messageId isKindOfClass:NSNumber.class] &&
		[self.nonForwardableMessageIds containsObject:m.messageId];
	BOOL hidden = !self.selecting || m.isService || nonForwardable;
	BOOL checked = !hidden && [m.messageId isKindOfClass:NSNumber.class] &&
		[self.selectedIds containsObject:m.messageId];
	[cell setSelectionChecked:checked
						image:(hidden ? nil : [self selectionGlyphChecked:checked])
		hidden:hidden
					 animated:NO];
	[self refreshPeerGesturesInCell:cell];
}

- (void)beginSelectionWithMessage:(int64_t)messageId {
	if (!self.selecting) {
		self.selecting = YES;
		self.rightItemBeforeSelection = self.navigationItem.rightBarButtonItem;
		self.titleViewBeforeSelection = self.navigationItem.titleView;
		self.navigationItem.titleView = nil;
		self.navigationItem.rightBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Cancel() bold:NO
									   target:self
									   action:@selector(endSelection)];
		[self buildSelectionPanel];
		[self selectionForwardButton].enabled = NO;
		[self refreshSelectionButtonAvailability];
		[self fetchMissingSelectionPermissions];
	}
	if (messageId != 0 && ![self.selectedIds containsObject:@(messageId)])
		[self.selectedIds addObject:@(messageId)];
	[self updateSelectionChrome];
	[self updateSelectionForwardAvailability];
	[self.table reloadData];
}

- (void)endSelection {
	self.selecting = NO;
	self.reportSelectionOptionId = nil;
	[self.selectedIds removeAllObjects];
	self.navigationItem.rightBarButtonItem = self.rightItemBeforeSelection;
	self.rightItemBeforeSelection = nil;
	UIView *panel = self.selectionPanel;
	self.selectionPanel = nil;
	[UIView animateWithDuration:0.2 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ panel.alpha = 0.0f; }
		completion:^(BOOL finished) { [panel removeFromSuperview]; }];
	self.navigationItem.title = nil;
	if (self.titleViewBeforeSelection) {
		self.navigationItem.titleView = self.titleViewBeforeSelection;
		self.titleViewBeforeSelection = nil;
	}
	[self.table reloadData];
}

- (void)toggleSelectionOfRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	if (!m || m.isService || ![m.messageId isKindOfClass:NSNumber.class])
		return;
	if ([self.nonForwardableMessageIds containsObject:m.messageId])
		return;
	BOOL picked = [self.selectedIds containsObject:m.messageId];
	for (TGMessagePresentation *member in [self messagesAtRow:row]) {
		NSNumber *messageId = member.messageId;
		if (![messageId isKindOfClass:NSNumber.class])
			continue;
		if (picked)
			[self.selectedIds removeObject:messageId];
		else if (![self.selectedIds containsObject:messageId])
			[self.selectedIds addObject:messageId];
	}

	if (!self.selectedIds.count) {
		[self endSelection];
		return;
	}
	[self updateSelectionChrome];
	[self updateSelectionSaveAvailability];
	[self updateSelectionCopyAvailability];
	[self updateSelectionForwardAvailability];
	[self.table reloadRowsAtIndexPaths:@[ [NSIndexPath indexPathForRow:row inSection:0] ]
					  withRowAnimation:UITableViewRowAnimationNone];
}

- (void)updateSelectionChrome {
	self.navigationItem.title = self.selecting
		? TGStr_Conversation_SelectedMessagesFormat((unsigned long)self.selectedIds.count)
		: nil;
}

- (void)buildSelectionPanel {
	CGRect b = self.view.bounds;
	const CGFloat height = kInputHeight;
	UIView *panel = [[UIView alloc] initWithFrame:
			CGRectMake(0, CGRectGetMaxY(self.inputBar.frame) - height,
				b.size.width, height)];
	panel.backgroundColor = [[TGTheme shared] inputBarColour];
	panel.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleTopMargin;

	UIImage *bar = [UIImage imageNamed:@"ConversationActionBar"];
	if (bar) {
		UIImageView *plate = [[UIImageView alloc] initWithFrame:
				CGRectMake(0, 0, b.size.width, height)];
		plate.image = [bar stretchableImageWithLeftCapWidth:0 topCapHeight:0];
		plate.autoresizingMask = UIViewAutoresizingFlexibleWidth |
			UIViewAutoresizingFlexibleHeight;
		[panel addSubview:plate];
	}

	NSArray *titles;
	if (self.reportSelectionOptionId.length)
		titles = @[ TGStr_ReportPeer_Report() ];
	else if ([TGContactsService isSecretChat:self.chatId])
		titles = @[ TGStr_Common_More(), TGStr_Common_Delete() ];
	else
		titles = @[ TGStr_Conversation_ContextMenuForward(),
			TGStr_Conversation_ContextMenuCopy(),
			TGStr_Conversation_LinkDialogSave(),
			TGStr_Common_More(),
			TGStr_Common_Delete() ];
	CGFloat slice = b.size.width / titles.count;
	for (NSInteger i = 0; i < titles.count; i++) {
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.frame = CGRectMake(floor(slice * i), 0,
			floor(slice * (i + 1)) - floor(slice * i), height);
		button.titleLabel.font = [UIFont boldSystemFontOfSize:14];
		[button setTitle:titles[i] forState:UIControlStateNormal];
		UIColor *ink = [titles[i] isEqualToString:TGStr_Common_Delete()]
			? [UIColor colorWithRed:0.78f green:0.16f blue:0.13f alpha:1.0f]
			: [[TGTheme shared] accentColour];
		[button setTitleColor:ink forState:UIControlStateNormal];
		[button setTitleColor:[ink colorWithAlphaComponent:0.4f]
					 forState:UIControlStateHighlighted];
		[button setTitleColor:[ink colorWithAlphaComponent:0.3f]
					 forState:UIControlStateDisabled];
		[button addTarget:self action:@selector(selectionButtonTapped:)
			forControlEvents:UIControlEventTouchUpInside];
		[panel addSubview:button];

		if (i > 0) {
			UIView *rule = [[UIView alloc] initWithFrame:
					CGRectMake(floor(slice * i), 7, kMessageLayoutRetinaPixel, height - 14)];
			rule.backgroundColor = [[TGTheme shared] separatorColour];
			[panel addSubview:rule];
		}
	}

	panel.alpha = 0.0f;
	[self.view addSubview:panel];
	self.selectionPanel = panel;
	[UIView animateWithDuration:0.2 delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{ panel.alpha = 1.0f; }
					 completion:nil];
}

- (UIButton *)selectionButtonWithTitle:(NSString *)title {
	for (UIView *view in self.selectionPanel.subviews) {
		if ([view isKindOfClass:UIButton.class] &&
			[[(UIButton *)view currentTitle] isEqualToString:title])
			return (UIButton *)view;
	}
	return nil;
}

- (UIButton *)selectionForwardButton {
	return [self selectionButtonWithTitle:TGStr_Conversation_ContextMenuForward()];
}

- (UIButton *)selectionSaveButton {
	return [self selectionButtonWithTitle:TGStr_Conversation_LinkDialogSave()];
}

- (UIButton *)selectionCopyButton {
	return [self selectionButtonWithTitle:TGStr_Conversation_ContextMenuCopy()];
}

- (void)updateSelectionSaveAvailability {
	BOOL anySelectedNonSaveable = NO;
	for (NSNumber *messageId in self.selectedIds) {
		if ([self.nonSaveableMessageIds containsObject:messageId]) {
			anySelectedNonSaveable = YES;
			break;
		}
	}
	[self selectionSaveButton].enabled = TGSelectionActionIsAvailable(
		self.chatHasProtectedContentKnown, self.chatHasProtectedContent,
		self.selectedIds.count > 0, anySelectedNonSaveable);
}

- (void)updateSelectionCopyAvailability {
	BOOL anySelectedNonCopyable = NO;
	for (NSNumber *messageId in self.selectedIds) {
		if ([self.nonCopyableMessageIds containsObject:messageId]) {
			anySelectedNonCopyable = YES;
			break;
		}
	}
	[self selectionCopyButton].enabled = TGSelectionActionIsAvailable(
		self.chatHasProtectedContentKnown, self.chatHasProtectedContent,
		self.selectedIds.count > 0, anySelectedNonCopyable);
}

- (void)installProtectedContentObserver {
	if (self.protectedContentObserver)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	self.protectedContentObserver = [TGChatProtectedContentDidChange observeOnMainQueue:^(TGChatProtectedContentDidChangePayload *payload) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId != chatId)
			return;
		if (payload.chatId != chatId)
			return;
		[strongSelf adoptProtectedContentFlag:payload.hasProtectedContent];
	}];
}

- (void)adoptProtectedContentFlag:(BOOL)hasProtectedContent {
	self.chatHasProtectedContentKnown = YES;
	self.chatHasProtectedContent = hasProtectedContent;
	[self updateSelectionForwardAvailability];
	[self updateSelectionSaveAvailability];
	[self updateSelectionCopyAvailability];
}

- (void)refreshSelectionButtonAvailability {
	[self updateSelectionForwardAvailability];
	if (self.chatHasProtectedContentKnown) {
		[self updateSelectionSaveAvailability];
		[self updateSelectionCopyAvailability];
		return;
	}
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[self installProtectedContentObserver];
	[TGProfileService managementInfoForChat:chatId completion:^(TGGroupInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId != chatId || error)
			return;
		[strongSelf adoptProtectedContentFlag:info.chat.hasProtectedContent];
	}];
}

- (void)updateSelectionForwardAvailability {
	UIButton *button = [self selectionForwardButton];
	if (!TGSelectionActionIsAvailable(self.chatHasProtectedContentKnown,
			self.chatHasProtectedContent, self.selectedIds.count > 0, NO)) {
		button.enabled = NO;
		return;
	}
	for (NSNumber *messageId in self.selectedIds) {
		if ([self.nonForwardableMessageIds containsObject:messageId] ||
			![self.forwardPermissionKnownMessageIds containsObject:messageId]) {
			button.enabled = NO;
			return;
		}
	}
	button.enabled = YES;
}

- (void)fetchMissingSelectionPermissions {
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId || m.isService || [self.selectionPermissionsRequested containsObject:messageId])
			continue;
		[self.selectionPermissionsRequested addObject:messageId];

		int64_t chatId = self.chatId;
		[TGMessageService messagePropertiesWithChatId:chatId messageId:messageId.longLongValue completion:^(TDMessageProperties *properties, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || strongSelf.chatId != chatId)
				return;
			[strongSelf.forwardPermissionKnownMessageIds addObject:messageId];
			if (error != nil || !properties.canBeSaved) {
				[strongSelf.nonSaveableMessageIds addObject:messageId];
				[strongSelf updateSelectionSaveAvailability];
			}
			if (error != nil || !properties.canBeCopied) {
				[strongSelf.nonCopyableMessageIds addObject:messageId];
				[strongSelf updateSelectionCopyAvailability];
			}
			if (error != nil || !properties.canBeDeletedForAllUsers)
				[strongSelf.nonDeletableForEveryoneMessageIds addObject:messageId];
			if (error != nil || !properties.canBeForwarded) {
				[strongSelf.nonForwardableMessageIds addObject:messageId];
				if ([strongSelf.selectedIds containsObject:messageId]) {
					[strongSelf.selectedIds removeObject:messageId];
					if (!strongSelf.selectedIds.count)
						[strongSelf endSelection];
					else
						[strongSelf updateSelectionChrome];
				}
				[strongSelf.table reloadData];
			}
			[strongSelf updateSelectionForwardAvailability];
		}];
	}
}

- (void)selectionButtonTapped:(UIButton *)button {
	if (!self.selectedIds.count)
		return;
	NSString *title = button.currentTitle;
	if (self.reportSelectionOptionId.length) {
		[self submitReportSelection];
		return;
	}
	if ([title isEqualToString:TGStr_Conversation_ContextMenuForward()])
		[self forwardSelected];
	else if ([title isEqualToString:TGStr_Conversation_ContextMenuCopy()])
		[self copySelected];
	else if ([title isEqualToString:TGStr_Conversation_LinkDialogSave()])
		[self saveSelectedToCameraRoll];
	else if ([title isEqualToString:TGStr_Common_More()])
		[self showSelectionMore];
	else
		[self confirmDeleteSelected];
}

- (void)submitReportSelection {
	NSArray *messageIds = [self.selectedIds copy];
	NSData *optionId = self.reportSelectionOptionId;
	self.reportSelectionOptionId = nil;
	[self endSelection];
	if (!messageIds.count)
		return;
	[self reportMessages:messageIds optionId:optionId text:@""];
}

- (void)showSelectionMore {
	if (self.selectedIds.count == 1) {
		[self openInfoForMessageId:[[self.selectedIds firstObject] longLongValue]];
		return;
	}
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_MessageDialogRetry() handler:^{
		[weakSelf runSelectionMore:TGStr_Conversation_MessageDialogRetry()];
	}]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:nil target:nil];
	UIButton *anchorButton = [self selectionButtonWithTitle:TGStr_Common_More()];
	[sheet tg_showFromRect:anchorButton.bounds inView:(anchorButton ?: self.view)];
}

- (void)runSelectionMore:(NSString *)chosen {
	if (![chosen isEqualToString:TGStr_Conversation_MessageDialogRetry()] || !self.selectedIds.count)
		return;
	NSArray *messageIds = [self.selectedIds copy];
	BOOL needAnotherReplyQuote = NO;
	BOOL needDropReply = NO;
	int64_t paidStarCount = 0;
	for (NSNumber *messageId in messageIds) {
		NSInteger row = [self rowForMessageId:messageId.longLongValue];
		TGMessagePresentation *found = (row != NSNotFound) ? [self messageAtRow:row] : nil;
		needAnotherReplyQuote = needAnotherReplyQuote || found.needAnotherReplyQuote;
		needDropReply = needDropReply || found.needDropReply;
		paidStarCount += found.requiredPaidMessageStarCount;
	}
	if (needAnotherReplyQuote) {
		[self presentQuoteOutdatedAlertForMessageIds:messageIds];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGMessageService resendMessagesWithChatId:self.chatId
									messageIds:messageIds
									 dropQuote:needDropReply
								 paidStarCount:paidStarCount
									completion:^(__unused TDMessages *messages, TDError *error) {
										TGChatViewController *strongSelf = weakSelf;
										if (!strongSelf)
											return;
										if (error)
											[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_Toast_CouldNotSendMessage() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
										[strongSelf endSelection];
										[strongSelf reload];
									}];
}

- (void)openInfoForMessageId:(int64_t)messageId {
	[self openInfoForMessageId:messageId section:nil];
}

- (void)openInfoForMessageId:(int64_t)messageId section:(NSString *)section {
	TGMessagePresentation *found = nil;
	for (TGMessagePresentation *m in self.messages) {
		if ([m.messageId isKindOfClass:NSNumber.class] &&
			m.message.identifier == messageId) {
			found = m;
			break;
		}
	}
	if (!found)
		return;

	TGMessageInfoViewController *info = [[TGMessageInfoViewController alloc] init];
	info.chatId = self.chatId;
	info.messageId = messageId;
	info.message = found.flat;
	info.presentation = found;
	info.group = self.group;
	info.canResend = [self canResendMessage:found];
	info.focusSection = section;
	__weak typeof(self) weakSelf = self;
	info.onOpenChat = ^(int64_t targetChatId, NSString *title) {
		[weakSelf openChatId:targetChatId title:title isGroup:YES];
	};
	if (self.selecting)
		[self endSelection];
	[self.navigationController pushViewController:info animated:YES];
}

- (void)forwardSelected {
	if (!self.selectedIds.count)
		return;
	NSMutableArray *ids = [self.selectedIds mutableCopy];
	[ids removeObjectsInArray:self.nonForwardableMessageIds.allObjects];
	if (!ids.count)
		return;
	self.forwardMessageId = 0;
	self.forwardIds = [ids copy];
	[self anchorSheetToView:[self selectionForwardButton]];
	[self showForwardOptions];
}

- (void)copySelected {
	if (self.chatHasProtectedContent) {
		[self endSelection];
		return;
	}
	NSMutableArray *lines = [NSMutableArray array];
	for (TGMessagePresentation *m in self.messages) {
		if (![m.messageId isKindOfClass:NSNumber.class] ||
			![self.selectedIds containsObject:m.messageId] ||
			[self.nonCopyableMessageIds containsObject:m.messageId])
			continue;
		NSString *body = [self originalTextOf:m];
		if (body.length)
			[lines addObject:body];
	}
	[UIPasteboard generalPasteboard].string = [lines componentsJoinedByString:@"\n"];
	[self endSelection];
}

- (BOOL)saveMediaMessageToCameraRoll:(TGMessagePresentation *)m {
	if ([self messageBurnsOnOpening:m])
		return NO;
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (self.chatHasProtectedContent || (messageId && [self.nonSaveableMessageIds containsObject:messageId]))
		return NO;
	TDMessageContentKind kind = m.kind;
	if (kind == TDMessageContentKindMessagePhoto) {
		NSNumber *fileId = [TGMessageMedia mediaOf:m.message].thumbnailFileId;
		if (!fileId)
			return NO;
		__weak typeof(self) weakForPhoto = self;
		[TGFileDownloadService downloadFile:[fileId longLongValue]
								 completion:^(NSString *path) {
									 if (!path.length)
										 return;
									 dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
										 UIImage *loaded = [UIImage imageWithContentsOfFile:path];
										 if (!loaded && [path.pathExtension.lowercaseString isEqualToString:@"webp"])
											 loaded = [UIImage convertFromWebP:path compressedData:nil error:nil];
										 if (!loaded)
											 return;
										 dispatch_async(dispatch_get_main_queue(), ^{
											 TGChatViewController *me = weakForPhoto;
											 if (!me)
												 return;
											 UIImageWriteToSavedPhotosAlbum(loaded, me,
												 @selector(image:didFinishSavingWithError:contextInfo:), NULL);
										 });
									 });
								 }];
		return YES;
	}
	if (kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageVideoNote) {
		NSNumber *docId = [TGMessageMedia mediaOf:m.message].fileId;
		if (!docId)
			return NO;
		__weak typeof(self) weakSelf = self;
		[TGFileDownloadService downloadFile:[docId longLongValue]
								 completion:^(NSString *path) {
									 TGChatViewController *strongSelf = weakSelf;
									 if (!strongSelf || !path)
										 return;
									 if (!UIVideoAtPathIsCompatibleWithSavedPhotosAlbum(path)) {
										 [strongSelf showAlertTitle:@"" message:TGStr_Chat_ThisVideoCannotBeSaved()];
										 return;
									 }
									 UISaveVideoAtPathToSavedPhotosAlbum(path, strongSelf,
										 @selector(video:didFinishSavingWithError:contextInfo:), NULL);
								 }];
		return YES;
	}
	return NO;
}

- (void)autosaveMessageIfNeeded:(TGMessagePresentation *)m {
	if (m.message.isOutgoing)
		return;
	NSString *category = TGAutosaveCategoryForKind(m.kind);
	if (!category)
		return;
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSNumber *fileId = [category isEqualToString:TGAutosaveCategoryPhoto] ? media.thumbnailFileId : media.fileId;
	if (!fileId)
		return;

	long long knownSize = [TGFileDownloadService knownStateOfFile:fileId.longLongValue].size;
	TDAutosaveSettingsScopeKind scope = [TGSettingsService autosaveScopeForChat:self.chatId];
	TDScopeAutosaveSettings *scopeSettings = [TGSettingsService autosaveSettingsForScope:scope];
	TDScopeAutosaveSettings *exception = [TGSettingsService autosaveExceptionForChat:self.chatId];
	if (!TGShouldAutosaveFile(scopeSettings, exception, category, knownSize))
		return;

	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService messagePropertiesWithChatId:chatId messageId:messageId.longLongValue completion:^(TDMessageProperties *properties, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId != chatId)
			return;
		if (error != nil || !properties.canBeSaved)
			return;
		[strongSelf saveMediaMessageToCameraRoll:m];
	}];
}

- (void)saveSelectedToCameraRoll {
	NSMutableArray *wanted = [NSMutableArray array];
	for (TGMessagePresentation *m in self.messages)
		if ([m.messageId isKindOfClass:NSNumber.class] &&
			[self.selectedIds containsObject:m.messageId])
			[wanted addObject:m];

	for (TGMessagePresentation *m in wanted)
		[self saveMediaMessageToCameraRoll:m];

	[self endSelection];
}

- (void)video:(NSString *)path didFinishSavingWithError:(NSError *)error
				 contextInfo:(void *)contextInfo {
	if (error) {
		[self showAlertTitle:@"" message:TGStr_Toast_CouldNotSaveMedia()];
		return;
	}
	[self showAlertTitle:@"" message:TGStr_WebApp_Download_SavedToPhotos()];
}

- (void)confirmDeleteSelected {
	BOOL secret = [TGContactsService isSecretChat:self.chatId];
	BOOL allDeletableForEveryone = YES;
	for (NSNumber *messageId in self.selectedIds) {
		if ([self.nonDeletableForEveryoneMessageIds containsObject:messageId]) {
			allDeletableForEveryone = NO;
			break;
		}
	}
	BOOL offerForEveryone = !secret && allDeletableForEveryone;
	NSString *title = TGStr_Chat_DeleteMessagesConfirmation((NSInteger)self.selectedIds.count);
	NSString *destructiveTitle = offerForEveryone ? TGStr_Stickers_Delete_ForEveryone() : TGStr_Common_Delete();
	__weak typeof(self) weakSelf = self;
	TGActionSheetAction *destructiveAction = [[TGActionSheetAction alloc] initWithTitle:destructiveTitle action:nil type:TGActionSheetActionTypeDestructive];
	destructiveAction.handler = ^{
		[weakSelf deleteSelectedForEveryone:[destructiveTitle isEqualToString:TGStr_Stickers_Delete_ForEveryone()]];
	};
	NSMutableArray *actions = [NSMutableArray arrayWithObject:destructiveAction];
	if (offerForEveryone)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_ChatList_DeleteForMe() handler:^{
			[weakSelf deleteSelectedForEveryone:NO];
		}]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:nil target:nil];
	UIButton *anchorButton = [self selectionButtonWithTitle:TGStr_Common_Delete()];
	[sheet tg_showFromRect:anchorButton.bounds inView:(anchorButton ?: self.view)];
}

- (void)deleteSelectedForEveryone:(BOOL)forEveryone {
	NSArray *ids = [self.selectedIds copy];
	if (!ids.count)
		return;
	int64_t chatId = self.chatId;

	NSMutableArray *left = [NSMutableArray array];
	for (TGMessagePresentation *m in self.messages)
		if (![m.messageId isKindOfClass:NSNumber.class] || ![ids containsObject:m.messageId])
			[left addObject:m];
	NSMutableArray *removed = [NSMutableArray array];
	for (TGMessagePresentation *m in self.messages)
		if (![left containsObject:m])
			[removed addObject:m];
	self.messages = left;
	[self endSelection];
	[self updateEmptyState];

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.view
					  text:(forEveryone ? TGStr_Chat_DeletedForEveryone() : TGStr_Chat_DeletedForYou())
				   seconds:5
					  kind:TGSnackbarKindDestructiveUndo
				  onCommit:^{
					  [TGMessageService deleteMessagesWithChatId:chatId
													  messageIds:ids
														  revoke:forEveryone
													  completion:^(__unused TDOk *ok, TDError *error) {
														  TGChatViewController *strongSelf = weakSelf;
														  if (!strongSelf)
															  return;
														  if (error) {
															  [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotDeleteMessages()];
															  [strongSelf reload];
														  }
													  }];
				  } onUndo:^{ [weakSelf restoreDeletedMessages:removed]; }];
}

- (UIImage *)selectionGlyphChecked:(BOOL)checked {
	CGSize size = CGSizeMake(26, 26);
	UIImage *glyph = TGRenderImage(size, NO, 0, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();
		CGRect ring = CGRectMake(1.5f, 1.5f, size.width - 3, size.height - 3);

		if (checked) {
			CGContextSetFillColorWithColor(ctx, [[TGTheme shared] accentColour].CGColor);
			CGContextFillEllipseInRect(ctx, ring);
			CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
			CGContextSetLineWidth(ctx, 2.0f);
			CGContextSetLineCap(ctx, kCGLineCapRound);
			CGContextMoveToPoint(ctx, 7.5f, 13.5f);
			CGContextAddLineToPoint(ctx, 11.5f, 17.5f);
			CGContextAddLineToPoint(ctx, 18.5f, 9.0f);
			CGContextStrokePath(ctx);
		} else {
			CGContextSetFillColorWithColor(ctx,
				[UIColor colorWithWhite:1.0f alpha:0.85f].CGColor);
			CGContextFillEllipseInRect(ctx, ring);
			CGContextSetStrokeColorWithColor(ctx,
				[UIColor colorWithWhite:0.62f alpha:1.0f].CGColor);
			CGContextSetLineWidth(ctx, 1.0f);
			CGContextStrokeEllipseInRect(ctx, ring);
		}
	});
	return glyph;
}

@end
