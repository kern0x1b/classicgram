#import "TGChatViewController.h"
#import "TGFriendlyError.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGChatViewControllerInternal.h"
#import "TGTranslationResponseStaleness.h"
#import "TGTranslationLanguageCode.h"
#import "TGClient.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGMessageService.h"
#import "TGSettingsService.h"
#import "TGClient+ChatState.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGRichText.h"
#import "TGTheme.h"
#import "TGSnackbar.h"
#import "TGActionSheet.h"
#import "TGPopupMenu.h"
#import "TGForwardPicker.h"
#import "TGClient+MessageContent.h"
#import "TGReactionPickerView.h"
#import "TGMessageActionsSheet.h"
#import "TGTextSelectionOverlay.h"
#import "TGStickerCatalogService.h"
#import "TGClient+Notifications.h"
#import "TGClient+SecretChats.h"
#import "TGClient+Groups.h"
#import "TGClient+Premium.h"
#import "TGQuotePickerViewController.h"
#import "TGAlertView.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import <MediaPlayer/MediaPlayer.h>
#import "TGLazyFramework.h"
#import "TGClient+Translation.h"
#import "TGClient+AiWriting.h"
#import "TGAssetPicker.h"
#import "TGSeenByViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+TDSenders.h"
#import "TGForwardChunking.h"
#import "TGContactsService.h"
#import "TGProfileService.h"
#import "TGChatService.h"

static const NSTimeInterval kTranscriptFallbackDelay = 30.0;

@implementation TGChatViewController (ActionHandlers)

- (void)performMessageAction:(NSString *)action {
	TGMessagePresentation *m = self.actionMessage;
	if (![m.messageId isKindOfClass:NSNumber.class])
		return;
	int64_t messageId = m.message.identifier;
	NSString *bodyText = [self originalTextOf:m];
	__weak typeof(self) weakSelf = self;

	if ([action isEqualToString:TGMessageActionReact]) {
		[self showReactionPickerForMessage:messageId
								  fromView:[self bubbleViewForMessageId:messageId]];

	} else if ([action isEqualToString:TGMessageActionSeenBy]) {
		if (self.actionsSheet.canGetViewers) {
			TGSeenByViewController *seenBy = [[TGSeenByViewController alloc] initWithMessageId:messageId chatId:self.chatId];
			[self.navigationController pushViewController:seenBy animated:YES];
		} else if (self.actionsSheet.canGetReadDate) {
			[TGMessageService readDateOfMessage:messageId
										   inChat:self.chatId
									   completion:^(NSString *status, NSTimeInterval when) {
										   TGChatViewController *strongSelf = weakSelf;
										   if (!strongSelf)
											   return;
										   NSString *detail = TGStr_Chat_NotReadYet();
										   if ([status isEqualToString:@"read"] && when > 0)
											   detail = [NSDateFormatter
												   localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:when]
																 dateStyle:NSDateFormatterShortStyle
																 timeStyle:NSDateFormatterShortStyle];
										   else if ([status isEqualToString:@"tooOld"])
											   detail = TGStr_Chat_TooOldToTell();
										   else if ([status isEqualToString:@"theirPrivacy"] ||
											   [status isEqualToString:@"myPrivacy"])
											   detail = TGStr_Chat_HiddenByPrivacy();
										   [strongSelf showAlertTitle:TGStr_DialogList_Read() message:detail];
									   }];
		}

	} else if ([action isEqualToString:TGMessageActionViewAuthor]) {
		[TGMessageService actualAuthorOfMessage:messageId
							   inChat:self.chatId
						   completion:^(NSString *name, int64_t userId) {
							   TGChatViewController *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   (void)userId;
							   [strongSelf showAlertTitle:TGStr_Chat_ViewAuthor() message:name];
						   }];

	} else if ([action isEqualToString:TGMessageActionReply]) {
		[self setComposeMode:TGComposeModeReply messageId:messageId];
		[self.sendButton setTitle:TGStr_MediaPicker_Send() forState:UIControlStateNormal];
		[self showComposeBanner:TGStr_Conversation_ReplyMessagePanelTitle(bodyText.length ? bodyText : (m.kind ?: TGStr_Call_Message()))];
		[self.input becomeFirstResponder];

	} else if ([action isEqualToString:TGMessageActionEdit] ||
		[action isEqualToString:TGMessageActionSuggestPostEditMessage]) {
		[self setComposeMode:TGComposeModeEdit messageId:messageId];
		self.editingIsCaption = [@[ @"messagePhoto", @"messageVideo", @"messageAnimation",
			@"messageDocument", @"messageAudio", @"messageVoiceNote" ] containsObject:m.kind];
		self.editingCaptionAboveMedia = m.captionAboveMedia;
		self.editingLinkPreviewOptions = m.linkPreviewOptions;
		self.preEditDraftText = self.input.text;
		[self seedPendingStyleEntitiesFromMessage:m];
		self.input.text = bodyText;
		[self inputChanged];
		[self.sendButton setTitle:TGStr_Conversation_LinkDialogSave() forState:UIControlStateNormal];
		[self showComposeBanner:TGStr_Chat_SendMessageMenu_EditMessage()];
		[self.input becomeFirstResponder];

	} else if ([action isEqualToString:TGMessageActionCopy]) {
		if (bodyText.length)
			[UIPasteboard generalPasteboard].string = bodyText;

	} else if ([action isEqualToString:TGMessageActionSelectText]) {
		[self beginTextSelectionForMessage:m];

	} else if ([action isEqualToString:TGMessageActionCopyLink]) {
		[TGMessageService linkForMessage:messageId inChat:self.chatId inThread:(self.threadId != 0)
							   completion:^(NSString *link, BOOL isPublic) {
								   TGChatViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (!link.length) {
									   [strongSelf showAlertTitle:@"" message:TGStr_Conversation_CouldNotGetLink()];
									   return;
								   }
								   [UIPasteboard generalPasteboard].string = link;
								   [strongSelf showAlertTitle:TGStr_Story_ToastLinkCopied() message:link];
							   }];

	} else if ([action isEqualToString:TGMessageActionForward]) {
		self.forwardMessageId = messageId;
		self.forwardIds = @[ @(messageId) ];
		[self showForwardOptions];

	} else if ([action isEqualToString:TGMessageActionSaveImage] ||
		[action isEqualToString:TGMessageActionSaveVideo]) {
		[self saveMediaMessageToCameraRoll:m];

	} else if ([action isEqualToString:TGMessageActionSaveGif]) {
		NSNumber *fileId = [TGMessageMedia mediaOf:m.message].fileId;
		if (fileId) {
			[TGStickerCatalogService saveGifWithFileId:[fileId longLongValue] completion:^(TDError *error) {
				TGChatViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				if (error != nil) {
					[strongSelf showAlertTitle:@"" message:TGStr_GifPicker_ThisGIFIsHostedOutsideTelegram()];
					return;
				}
				[TGSnackbar showInView:strongSelf.view text:TGStr_Gallery_GifSaved() seconds:2 onCommit:nil];
			}];
		}

	} else if ([action isEqualToString:TGMessageActionSetNotificationSound]) {
		[TGMessageService notificationSoundPathForMessage:messageId
										  inChat:self.chatId
									  completion:^(NSString *path, NSString *error) {
										  TGChatViewController *strongSelf = weakSelf;
										  if (!strongSelf)
											  return;
										  (void)error;
										  if (!path.length)
											  return;
										  [TGSettingsService addSavedNotificationSoundAtPath:path completion:^(TDNotificationSound *sound, TDError *soundError) {
											  TGChatViewController *innerSelf = weakSelf;
											  if (!innerSelf)
												  return;
											  if (soundError) {
												  [TGSnackbar showInView:innerSelf.view text:TGStr_Toast_CouldNotChangeNotificationSettings() seconds:2 onCommit:nil];
												  return;
											  }
											  [TGSnackbar showInView:innerSelf.view text:TGStr_Notifications_UploadSuccess_Title() seconds:2 onCommit:nil];
										  }];
									  }];

	} else if ([action isEqualToString:TGMessageActionTranslate]) {
		[self translateMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionSummarize]) {
		[self summarizeMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionTranscribe]) {
		[self transcribeMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionQuote]) {
		[self pickQuoteFromMessage:m];

	} else if ([action isEqualToString:TGMessageActionPin]) {
		[self showPinOptionsForMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionUnpin]) {
		[TGMessageService unpinChatMessageWithChatId:self.chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *error) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf)
									 return;
								 if (error) {
									 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotUnpinMessage()];
									 return;
								 }
								 [strongSelf loadPinnedMessage];
							 }];

	} else if ([action isEqualToString:TGMessageActionSelect]) {
		[self beginSelectionWithMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionReport]) {
		self.reportMessageIds = @[ @(messageId) ];
		[self reportMessages:@[ @(messageId) ] optionId:[NSData data]];

	} else if ([action isEqualToString:TGMessageActionDeleteForMe]) {
		[self deleteMessage:m forEveryone:[TGContactsService isSecretChat:self.chatId]];

	} else if ([action isEqualToString:TGMessageActionDeleteForEveryone]) {
		[self deleteMessage:m forEveryone:YES];

	} else if ([action isEqualToString:TGMessageActionFactCheck]) {
		[self showFactCheckPromptForMessage:messageId
								   existing:m.factCheckText];

	} else if ([action isEqualToString:TGMessageActionApprovePost]) {
		NSString *senderName = [TGContactsService nameForUserId:TGMessageSenderUserId(m)];
		[self confirmApproveSuggestedPost:messageId price:TGMessageSuggestedPostPrice(m) senderName:senderName];

	} else if ([action isEqualToString:TGMessageActionDeclinePost]) {
		[self showDeclineSuggestedPostPrompt:messageId];

	} else if ([action isEqualToString:TGMessageActionSuggestPost]) {
		[self beginSuggestPostForMessageId:messageId currentPrice:TGMessageSuggestedPostPrice(m)];
	}
	self.actionMessage = nil;
}

- (void)confirmApproveSuggestedPost:(int64_t)messageId price:(NSString *)price senderName:(NSString *)senderName {
	NSString *message = price.length
		? TGStr_Chat_PostApproval_WillPay(price)
		: TGStr_Chat_PostSuggestion_Approve_AdminConfirmationText(senderName.length ? senderName : TGStr_Notification_ForwardFromUnknownUser());
	__weak typeof(self) weakSelf = self;
	TGAlertView *confirm = [[TGAlertView alloc] initWithTitle:TGStr_Chat_PostApproval_Message_ActionApprove()
		message:message
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Chat_PostApproval_Message_ActionApprove()
		completionBlock:^(bool okButtonPressed) {
			if (okButtonPressed)
				[weakSelf performApproveSuggestedPost];
		}];
	self.suggestedPostMessageId = messageId;
	[confirm show];
}

- (void)performApproveSuggestedPost {
	int64_t messageId = self.suggestedPostMessageId;
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService approveSuggestedPostWithChatId:chatId messageId:messageId sendDate:0 completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotApproveSuggestedPost()];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)showDeclineSuggestedPostPrompt:(int64_t)messageId {
	self.suggestedPostMessageId = messageId;
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAsk = nil;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Chat_PostApproval_Message_ActionReject()
		message:nil
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Call_Decline()
		completionBlock:^(bool okButtonPressed) {
			if (!okButtonPressed)
				return;
			NSString *comment = [weakAsk textFieldAtIndex:0].text;
			[weakSelf performDeclineSuggestedPostWithComment:comment];
		}];
	weakAsk = ask;
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)]) {
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
		[ask textFieldAtIndex:0].placeholder = TGStr_Chat_PostSuggestion_Reject_Placeholder();
	}
	[ask show];
}

- (void)beginSuggestPostForMessageId:(int64_t)messageId currentPrice:(NSString *)priceText {
	self.suggestedPostMessageId = messageId;
	BOOL editing = priceText.length > 0;
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAlert = nil;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:(editing ? TGStr_Chat_ContextMenu_SuggestedPost_EditPrice() : TGStr_Chat_ContextMenu_SuggestedPost_Create())
		message:TGStr_Chat_PostSuggestion_Suggest_OfferDescriptionStars(self.chatTitle.length ? self.chatTitle : TGStr_ChatList_UnnamedChat())
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Common_Next()
		completionBlock:^(bool okButtonPressed) {
			if (!okButtonPressed)
				return;
			NSString *priceText = [weakAlert textFieldAtIndex:0].text;
			weakSelf.suggestPostStarCount = MAX(0, [priceText longLongValue]);
			[weakSelf showSuggestPostTimingSheet];
		}];
	weakAlert = alert;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypeNumberPad;
		[alert textFieldAtIndex:0].text = @"0";
	}
	[alert show];
}

- (void)showSuggestPostTimingSheet {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	for (NSString *title in @[ TGStr_SuggestPost_SetTimeFormat_Any(), TGStr_SuggestPost_SetTime_Label() ])
		[actions addObject:[TGActionSheetAction actionWithTitle:title handler:^{
			[weakSelf runSuggestPostTimingOption:title];
		}]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:nil target:nil];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)runSuggestPostTimingOption:(NSString *)title {
	if ([title isEqualToString:TGStr_SuggestPost_SetTimeFormat_Any()]) {
		[self performAddOfferWithSendDate:0];
		return;
	}
	self.suggestPostMessageIdForSchedule = self.suggestedPostMessageId;
	[self showSchedulePicker];
}

- (void)performAddOfferWithSendDate:(int64_t)sendDate {
	int64_t messageId = self.suggestedPostMessageId;
	int64_t starCount = self.suggestPostStarCount;
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService addOfferForMessage:messageId
						inChat:chatId
					 starCount:starCount
					  sendDate:sendDate
					completion:^(TDError *error) {
						TGChatViewController *strongSelf = weakSelf;
						if (!strongSelf)
							return;
						if (error) {
							[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotSuggestPost()];
							return;
						}
						[strongSelf reload];
					}];
}

- (void)performDeclineSuggestedPostWithComment:(NSString *)comment {
	int64_t messageId = self.suggestedPostMessageId;
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService declineSuggestedPostWithChatId:chatId messageId:messageId comment:comment completion:^(__unused TDOk *ok, TDError *error) {
									 TGChatViewController *strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 if (error) {
										 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotDeclineSuggestedPost()];
										 return;
									 }
									 [strongSelf reload];
								 }];
}

- (void)showFactCheckPromptForMessage:(int64_t)messageId existing:(NSString *)existing {
	self.factCheckMessageId = messageId;
	BOOL hasExisting = [existing isKindOfClass:NSString.class] && existing.length > 0;
	if (!hasExisting) {
		[self presentFactCheckFieldWithText:nil];
		return;
	}
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_ContextMenuEditFactCheck() action:@"edit"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_ContextMenuRemoveFactCheck() action:@"remove" type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel] ];
	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil
														actions:actions
													actionBlock:^(__unused id target, NSString *action) {
														TGChatViewController *strongSelf = weakSelf;
														if ([action isEqualToString:@"edit"])
															[strongSelf presentFactCheckFieldWithText:existing];
														else if ([action isEqualToString:@"remove"])
															[strongSelf applyFactCheckText:@""];
													}
														 target:self];
	[sheet tg_showFromRect:self.messageActionsAnchor inView:self.view];
}

- (void)presentFactCheckFieldWithText:(NSString *)existing {
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAsk = nil;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Message_FactCheck()
		message:TGStr_FactCheck_Placeholder()
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Conversation_LinkDialogSave()
		completionBlock:^(bool okButtonPressed) {
			if (!okButtonPressed)
				return;
			NSString *text = [weakAsk textFieldAtIndex:0].text;
			if (!text.length)
				return;
			[weakSelf applyFactCheckText:text];
		}];
	weakAsk = ask;
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	if (existing.length && [ask respondsToSelector:@selector(textFieldAtIndex:)])
		[ask textFieldAtIndex:0].text = existing;
	[ask show];
}

- (void)applyFactCheckText:(NSString *)text {
	int64_t messageId = self.factCheckMessageId;
	if (!messageId)
		return;

	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService setFactCheck:text forMessage:messageId inChat:chatId
						 completion:^(BOOL ok) {
							 TGChatViewController *strongSelf = weakSelf;
							 if (!strongSelf)
								 return;
							 if (!ok) {
								 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotSaveFactCheck()];
								 return;
							 }
							 [strongSelf reload];
						 }];
}

- (void)deleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone {
	BOOL isPaidSuggestedPost = m.message.isPaidStarSuggestedPost || m.message.isPaidGramSuggestedPost;
	if (!isPaidSuggestedPost) {
		[self performDeleteMessage:m forEveryone:forEveryone];
		return;
	}

	self.pendingDeleteMessage = m;
	self.pendingDeleteForEveryone = forEveryone;
	NSTimeInterval sentAt = m.message.date;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService optionNamed:@"suggested_post_lifetime_min" completion:^(TDOptionValue *value, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSNumber *lifetime = error ? nil : TGNetworkOptionNumber(value);
		NSTimeInterval lifetimeMin = lifetime ? [lifetime doubleValue] : -1;
		NSTimeInterval elapsed = [[NSDate date] timeIntervalSince1970] - sentAt;
		if (lifetimeMin >= 0 && sentAt > 0 && elapsed >= lifetimeMin) {
			TGMessagePresentation *readyMessage = strongSelf.pendingDeleteMessage;
			BOOL readyForEveryone = strongSelf.pendingDeleteForEveryone;
			strongSelf.pendingDeleteMessage = nil;
			[strongSelf performDeleteMessage:readyMessage forEveryone:readyForEveryone];
			return;
		}
		TGMessagePresentation *pendingMessage = strongSelf.pendingDeleteMessage;
		BOOL pendingForEveryone = strongSelf.pendingDeleteForEveryone;
		strongSelf.pendingDeleteMessage = nil;
		if (!pendingMessage)
			return;
		__weak typeof(strongSelf) weakOwner = strongSelf;
		NSInteger row = [strongSelf rowForMessageId:pendingMessage.message.identifier];
		CGRect anchorRect = (row != NSNotFound)
			? [strongSelf.table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]]
			: strongSelf.table.bounds;
		[TGActionSheet confirmDestructiveWithTitle:TGStr_Chat_PostApproval_DeleteWarning_Text()
								  destructiveTitle:TGStr_Common_Delete()
										  fromRect:anchorRect
											inView:strongSelf.table
										completion:^{
											[weakOwner performDeleteMessage:pendingMessage forEveryone:pendingForEveryone];
										}
										 cancelled:nil];
	}];
}

- (void)performDeleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone {
	int64_t messageId = m.message.identifier;
	int64_t chatId = self.chatId;

	NSMutableArray *without = [self.messages mutableCopy];
	[without removeObject:m];
	self.messages = without;
	[self.table reloadData];
	[self updateEmptyState];

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.view
					  text:(forEveryone ? TGStr_Chat_DeletedForEveryone() : TGStr_Chat_DeletedForYou())
				   seconds:5
					  kind:TGSnackbarKindDestructiveUndo
				  onCommit:^{
					  [TGMessageService deleteMessagesWithChatId:chatId
													messageIds:@[ @(messageId) ]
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
				  }];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [weakSelf reload]; });

	[self offerModerationForMessage:m];
}

- (void)offerModerationForMessage:(TGMessagePresentation *)m {
	if (!self.group || m.message.isOutgoing)
		return;
	int64_t senderId = TGMessageSenderUserId(m);
	if (senderId <= 0)
		return;
	if (!self.view.window)
		return;

	__weak typeof(self) weakSelf = self;
	[TGGroupService myMemberInGroup:self.chatId
							  completion:^(TDChatMember *member, TDError *error) {
								  TGChatViewController *strongSelf = weakSelf;
								  if (!strongSelf || !member || !strongSelf.view.window)
									  return;
								  NSDictionary *rights = TGGroupsAdministratorRightFlags(member.status);
								  BOOL isCreator = member.status.kind == TDChatMemberStatusKindChatMemberStatusCreator;
								  BOOL canRestrict = [rights[@"can_restrict_members"] boolValue] || isCreator;
								  BOOL canDeleteMessages = [rights[@"can_delete_messages"] boolValue] || isCreator;
								  if (!canRestrict && !canDeleteMessages)
									  return;

								  [TGGroupService groupInfoForChatId:strongSelf.chatId
												 completion:^(__unused TDChat *chat, __unused TDBasicGroup *basicGroup, __unused TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, __unused TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
													 TGChatViewController *innerSelf = weakSelf;
													 if (!innerSelf || !innerSelf.view.window)
														 return;
													 BOOL canDeleteAllFromUser = canDeleteMessages && !error && supergroup != nil;
													 if (!canRestrict && !canDeleteAllFromUser)
														 return;

													 NSString *name = [TGContactsService nameForUserId:senderId];
													 if (!name.length)
														 name = TGStr_Notification_ForwardFromUnknownUser();
													 innerSelf.moderationUserId = senderId;
													 innerSelf.moderationName = name;
													 innerSelf.moderationMessageIds = [m.messageId isKindOfClass:NSNumber.class]
															 ? @[ m.messageId ]
															 : nil;

													 NSMutableArray *titles = [NSMutableArray array];
													 if (canDeleteAllFromUser)
														 [titles addObject:TGStr_Chat_AdminActionSheet_DeleteAllMessages()];
													 if (canRestrict) {
														 [titles addObject:TGStr_Conversation_ContextMenuBanFull()];
														 [titles addObject:TGStr_Conversation_ReportSpam()];
													 }

													 __weak typeof(innerSelf) weakInnerSelf = innerSelf;
													 NSMutableArray *actions = [NSMutableArray array];
													 for (NSString *title in titles)
														 [actions addObject:[TGActionSheetAction actionWithTitle:title handler:^{
															 [weakInnerSelf runModerationAction:title];
														 }]];
													 [actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Done() action:nil type:TGActionSheetActionTypeCancel]];
													 TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:name actions:actions actionBlock:nil target:nil];
													 [sheet tg_showFromRect:CGRectMake(CGRectGetMidX(innerSelf.view.bounds), CGRectGetMidY(innerSelf.view.bounds), 1, 1) inView:innerSelf.view];
												 }];
							  }];
}

- (void)runModerationAction:(NSString *)action {
	if (!self.moderationUserId || !action.length)
		return;
	if (![action isEqualToString:TGStr_Chat_AdminActionSheet_DeleteAllMessages()] &&
		![action isEqualToString:TGStr_Conversation_ContextMenuBanFull()] &&
		![action isEqualToString:TGStr_Conversation_ReportSpam()])
		return;

	self.pendingModerationAction = action;
	__weak typeof(self) weakSelf = self;
	TGActionSheetAction *confirmAction = [[TGActionSheetAction alloc] initWithTitle:action action:nil type:TGActionSheetActionTypeDestructive];
	confirmAction.handler = ^{
		NSString *pending = weakSelf.pendingModerationAction;
		weakSelf.pendingModerationAction = nil;
		if (pending.length)
			[weakSelf performModerationAction:pending];
	};
	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancelAction.handler = ^{
		weakSelf.pendingModerationAction = nil;
	};
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:self.moderationName actions:@[ confirmAction, cancelAction ] actionBlock:nil target:nil];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)performModerationAction:(NSString *)action {
	int64_t userId = self.moderationUserId;
	if (!userId)
		return;

	if ([action isEqualToString:TGStr_Chat_AdminActionSheet_DeleteAllMessages()]) {
		__weak typeof(self) weakSelf = self;
		[TGGroupService deleteMessagesFromUser:userId
								inChat:self.chatId
							completion:^(TDError *error) {
								TGChatViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (error) {
									[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotDeleteMessages()];
									return;
								}
								[strongSelf reload];
							}];
		return;
	}
	if ([action isEqualToString:TGStr_Conversation_ContextMenuBanFull()]) {
		__weak typeof(self) weakSelf = self;
		[TGGroupService banMember:userId
				   inGroup:self.chatId
				 untilDate:0
			revokeMessages:NO
				completion:^(TDError *error) {
					TGChatViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if (error)
						[strongSelf showAlertTitle:@"" message:TGStr_Chat_CouldNotBanMember()];
				}];
		return;
	}
	if ([action isEqualToString:TGStr_Conversation_ReportSpam()] && self.moderationMessageIds.count) {
		__weak typeof(self) weakSelf = self;
		[TGGroupService reportSpamMessages:self.moderationMessageIds inGroup:self.chatId
									completion:^(TDError *error) {
										TGChatViewController *strongSelf = weakSelf;
										if (!strongSelf)
											return;
										[strongSelf showAlertTitle:@"" message:(error == nil
												? TGStr_Report_Succeed()
												: TGStr_Report_Failed())];
									}];
	}
}

- (void)showPinOptionsForMessage:(int64_t)messageId {
	self.pinMessageId = messageId;
	__weak typeof(self) weakSelf = self;
	NSMutableArray *titles = [NSMutableArray arrayWithObjects:TGStr_Conversation_PinMessageAlert_PinAndNotifyMembers(), TGStr_Conversation_PinMessageAlert_OnlyPin(), nil];
	if (!self.group)
		[titles addObject:TGStr_Conversation_PinMessagesForMe()];
	NSMutableArray *actions = [NSMutableArray array];
	for (NSString *title in titles)
		[actions addObject:[TGActionSheetAction actionWithTitle:title handler:^{
			[weakSelf runPinOption:title];
		}]];
	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancelAction.handler = ^{
		weakSelf.pinMessageId = 0;
	};
	[actions addObject:cancelAction];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Conversation_PinOlderMessageAlertTitle() actions:actions actionBlock:nil target:nil];
	UIView *anchor = [self bubbleViewForMessageId:messageId];
	[sheet tg_showFromRect:anchor.bounds inView:anchor];
}

- (void)runPinOption:(NSString *)chosen {
	int64_t messageId = self.pinMessageId;
	self.pinMessageId = 0;
	if (!messageId || !chosen.length)
		return;
	BOOL silently = [chosen isEqualToString:TGStr_Conversation_PinMessageAlert_OnlyPin()] ||
		[chosen isEqualToString:TGStr_Conversation_PinMessagesForMe()];
	BOOL onlyForMe = [chosen isEqualToString:TGStr_Conversation_PinMessagesForMe()];

	__weak typeof(self) weakSelf = self;
	[TGMessageService pinChatMessageWithChatId:self.chatId messageId:messageId disableNotification:silently onlyForSelf:onlyForMe completion:^(__unused TDOk *ok, TDError *error) {
							TGChatViewController *strongSelf = weakSelf;
							if (!strongSelf)
								return;
							if (error) {
								[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotPinMessage()];
								return;
							}
							[strongSelf loadPinnedMessage];
						}];
}

- (void)showForwardOptions {
	NSString *title = (self.forwardIds.count > 1)
		? TGStr_Conversation_ForwardOptions_ForwardTitle((NSInteger)self.forwardIds.count)
		: TGStr_Conversation_ForwardOptions_ForwardTitleSingle();
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_ForwardTitle() handler:^{
		[weakSelf forwardWithCopy:NO removeCaptions:NO];
	}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_ForwardOptions_HideSendersName() handler:^{
		[weakSelf forwardWithCopy:YES removeCaptions:NO];
	}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_ForwardOptions_HideCaption() handler:^{
		[weakSelf forwardWithCopy:YES removeCaptions:YES];
	}]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:nil target:nil];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)forwardWithCopy:(BOOL)asCopy removeCaptions:(BOOL)removeCaptions {
	NSArray *ids = self.forwardIds.count ? [self.forwardIds copy]
										 : (self.forwardMessageId ? @[ @(self.forwardMessageId) ] : nil);
	if (!ids.count)
		return;
	NSArray *sortedIds = [ids sortedArrayUsingSelector:@selector(compare:)];
	NSArray *idChunks = TGChunkedForwardMessageIds(sortedIds, TGForwardMessagesMaxChunkSize);
	NSUInteger requestedPerTarget = sortedIds.count;
	BOOL silent = self.sendSilently;

	TGForwardPicker *picker = [[TGForwardPicker alloc] init];
	picker.allowsMultiplePicks = YES;
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(NSArray *chatIds) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !chatIds.count)
			return;

		NSMutableArray *problemTargets = [NSMutableArray array];
		__block NSUInteger pendingTargets = chatIds.count;
		void (^reportResults)(void) = ^{
			TGChatViewController *innerSelf = weakSelf;
			if (innerSelf)
				[innerSelf reportForwardProblems:problemTargets requestedPerTarget:requestedPerTarget];
		};

		for (NSNumber *targetChatId in chatIds) {
			int64_t toChatId = [targetChatId longLongValue];
			[strongSelf forwardChunks:idChunks
							  atIndex:0
							   toChat:toChatId
							   asCopy:asCopy
					   removeCaptions:removeCaptions
							   silent:silent
							forwarded:0
						   completion:^(NSUInteger totalForwarded) {
							   if (totalForwarded < requestedPerTarget)
								   [problemTargets addObject:@{
									   @"chatId" : @(toChatId),
									   @"forwarded" : @(totalForwarded),
								   }];
							   if (--pendingTargets == 0)
								   reportResults();
						   }];
		}
		strongSelf.forwardIds = nil;
		strongSelf.forwardMessageId = 0;
		if (strongSelf.selecting)
			[strongSelf endSelection];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)forwardChunks:(NSArray *)idChunks
			  atIndex:(NSUInteger)chunkIndex
			   toChat:(int64_t)toChatId
			   asCopy:(BOOL)asCopy
	   removeCaptions:(BOOL)removeCaptions
			   silent:(BOOL)silent
			forwarded:(NSUInteger)forwardedSoFar
		   completion:(void (^)(NSUInteger))completion {
	if (chunkIndex >= idChunks.count) {
		if (completion)
			completion(forwardedSoFar);
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGMessageService forwardMessages:idChunks[chunkIndex]
							  fromChat:self.chatId
								toChat:toChatId
								thread:0
								asCopy:asCopy
						removeCaptions:removeCaptions
								silent:silent
							completion:^(TDMessages *forwarded, TDError *error) {
								TGChatViewController *strongSelf = weakSelf;
								if (!strongSelf)
									return;
								NSUInteger forwardedNow = error ? 0 : forwarded.messages.count;
								[strongSelf forwardChunks:idChunks
												  atIndex:chunkIndex + 1
												   toChat:toChatId
												   asCopy:asCopy
										   removeCaptions:removeCaptions
												   silent:silent
												forwarded:forwardedSoFar + forwardedNow
											   completion:completion];
							}];
}

- (void)reportForwardProblems:(NSArray *)problemTargets requestedPerTarget:(NSUInteger)requestedPerTarget {
	if (!problemTargets.count)
		return;

	if (problemTargets.count == 1) {
		NSDictionary *info = problemTargets.firstObject;
		int64_t chatId = [info[@"chatId"] longLongValue];
		NSUInteger forwarded = [info[@"forwarded"] unsignedIntegerValue];
		NSString *name = [TGChatService cachedTitleForChatId:chatId];
		if (!forwarded) {
			NSString *message = name.length
				? TGStr_Toast_CouldNotForwardToChatFormat(name)
				: TGStr_Toast_CouldNotForwardMessages();
			[self showAlertTitle:@"" message:message];
			return;
		}
		NSString *message = name.length
			? TGStr_Toast_SomeMessagesForwardedToChatFormat((unsigned long)forwarded, (unsigned long)requestedPerTarget, name)
			: TGStr_Toast_SomeMessagesNotForwarded();
		[TGSnackbar showInView:self.view text:message seconds:2 onCommit:nil];
		return;
	}

	NSMutableArray *failedNames = [NSMutableArray array];
	BOOL anyPartial = NO;
	BOOL anyUnnamed = NO;
	NSUInteger totalForwarded = 0;
	for (NSDictionary *info in problemTargets) {
		NSUInteger forwarded = [info[@"forwarded"] unsignedIntegerValue];
		totalForwarded += forwarded;
		if (forwarded > 0)
			anyPartial = YES;
		NSString *name = [TGChatService cachedTitleForChatId:[info[@"chatId"] longLongValue]];
		if (name.length)
			[failedNames addObject:name];
		else
			anyUnnamed = YES;
	}

	if (!anyPartial && !anyUnnamed) {
		NSString *message = TGStr_Toast_CouldNotForwardToChatFormat([failedNames componentsJoinedByString:@", "]);
		[self showAlertTitle:@"" message:message];
		return;
	}

	if (!totalForwarded) {
		[self showAlertTitle:@"" message:TGStr_Toast_CouldNotForwardMessages()];
		return;
	}

	[TGSnackbar showInView:self.view
						text:TGStr_Toast_SomeMessagesNotForwarded()
					 seconds:2
					onCommit:nil];
}

- (void)pickQuoteFromMessage:(TGMessagePresentation *)m {
	if (![m.messageId isKindOfClass:NSNumber.class])
		return;
	if (![self messageHasQuotableText:m])
		return;
	NSString *whole = [self originalTextOf:m];
	if (!whole.length)
		return;

	NSArray *entities = [self originalEntitiesOf:m];
	int64_t messageId = m.message.identifier;
	NSString *author = m.message.isOutgoing
		? TGStr_DialogList_You()
		: [TGContactsService nameForUserId:TGMessageSenderUserId(m)];

	TGQuotePickerViewController *picker =
		[[TGQuotePickerViewController alloc] initWithText:whole entities:entities author:author];
	__weak typeof(self) weakSelf = self;
	picker.onQuote = ^(NSString *fragment, NSArray *quoteEntities, NSInteger position) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !fragment.length)
			return;
		[strongSelf setComposeMode:TGComposeModeReply messageId:messageId];
		strongSelf.replyQuoteText = fragment;
		strongSelf.replyQuoteEntities = quoteEntities;
		strongSelf.replyQuotePosition = position;
		[strongSelf.sendButton setTitle:TGStr_MediaPicker_Send() forState:UIControlStateNormal];
		[strongSelf showComposeBanner:TGStr_Chat_ReplyPanel_ReplyTo(strongSelf.replyQuoteText)];
		[strongSelf.input becomeFirstResponder];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (BOOL)messageCanBeTranscribed:(TGMessagePresentation *)m {
	NSString *kind = [m.kind isKindOfClass:NSString.class] ? m.kind : nil;
	if (![kind isEqualToString:@"messageVoiceNote"] && ![kind isEqualToString:@"messageVideoNote"])
		return NO;
	return ![self messageBurnsOnOpening:m];
}

- (NSString *)transcriptFor:(TGMessagePresentation *)m {
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (!messageId)
		return nil;
	NSString *text = self.transcripts[messageId];
	return [text isKindOfClass:NSString.class] && text.length ? text : nil;
}

- (void)transcribeMessage:(int64_t)messageId {
	NSNumber *key = @(messageId);
	if (self.transcripts[key]) {
		[self.transcriptsPending removeObject:key];
		[self.transcripts removeObjectForKey:key];
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}
	if ([self.transcriptsPending containsObject:key])
		return;

	TDSpeechRecognitionResult *syncedTranscript = nil;
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.identifier != messageId)
			continue;
		syncedTranscript = TGTranscriptOfMessage(m.message);
		break;
	}
	if (syncedTranscript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultText) {
		NSString *text = TGTranscriptText(syncedTranscript);
		self.transcripts[key] = text.length ? text : TGStr_Message_AudioTranscription_ErrorEmpty();
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}

	[self.transcriptsPending addObject:key];
	self.transcripts[key] = TGStr_Chat_InProgress();
	[self tg_invalidateLayoutForMessageId:messageId];
	[self.table reloadData];

	__weak typeof(self) weakSelf = self;
	[TGMessageService recognizeSpeechWithChatId:self.chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf.transcriptsPending removeObject:key];
			[strongSelf.transcripts removeObjectForKey:key];
			[strongSelf tg_invalidateLayoutForMessageId:messageId];
			[strongSelf.table reloadData];
			[strongSelf showTranscriptionFailureAlertFor:error.message];
			return;
		}
		[strongSelf scheduleTranscriptFallbackCheckForMessage:messageId];
	}];
}

- (void)scheduleTranscriptFallbackCheckForMessage:(int64_t)messageId {
	NSNumber *key = @(messageId);
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kTranscriptFallbackDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || ![strongSelf.transcriptsPending containsObject:key])
				return;

			[TGMessageService speechTranscriptForMessage:messageId
										inChat:strongSelf.chatId
									completion:^(TDSpeechRecognitionResult *transcript) {
										TGChatViewController *innerSelf = weakSelf;
										if (!innerSelf || ![innerSelf.transcriptsPending containsObject:key])
											return;

										if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultText) {
											NSString *text = TGTranscriptText(transcript);
											[innerSelf.transcriptsPending removeObject:key];
											innerSelf.transcripts[key] = text.length ? text : TGStr_Message_AudioTranscription_ErrorEmpty();
											[innerSelf tg_invalidateLayoutForMessageId:messageId];
											[innerSelf.table reloadData];
											return;
										}
										if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultError) {
											NSString *reason = TGTranscriptErrorText(transcript);
											[innerSelf.transcriptsPending removeObject:key];
											[innerSelf.transcripts removeObjectForKey:key];
											[innerSelf tg_invalidateLayoutForMessageId:messageId];
											[innerSelf.table reloadData];
											[innerSelf showTranscriptionFailureAlertFor:reason];
											return;
										}
									}];
		});
}

- (BOOL)transcriptionUpsellRequiredFor:(NSString *)errorMessage {
	if (!errorMessage.length)
		return NO;
	if ([self aiPremiumRequiredFor:errorMessage])
		return YES;
	return [errorMessage rangeOfString:@"Too Many Requests" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

- (void)showTranscriptionFailureAlertFor:(NSString *)errorMessage {
	if ([self transcriptionUpsellRequiredFor:errorMessage]) {
		[self showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
					  message:TGStr_TextProcessing_LimitToast_Text()];
		return;
	}
	NSString *fallback = TGStr_Message_AudioTranscription_ErrorEmpty();
	[self showAlertTitle:@"" message:TGFriendlyErrorText(errorMessage, fallback)];
}

- (void)translateMessage:(int64_t)messageId {
	NSNumber *key = @(messageId);
	if (self.translations[key]) {
		[self.translations removeObjectForKey:key];
		[self.translationEntities removeObjectForKey:key];
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}
	if (self.translationsPending[key])
		return;

	NSString *preferred = [[NSLocale preferredLanguages] firstObject];
	NSString *language = TGTranslationLanguageCodeForLocaleIdentifier(preferred);
	if (!language.length) {
		[self showAlertTitle:@"" message:TGStr_Login_UnknownError()];
		return;
	}
	NSNumber *generation = @(++self.translationRequestGeneration);
	self.translationsPending[key] = generation;
	__weak typeof(self) weakSelf = self;
	[TGMessageService translateMessage:messageId
								 inChat:self.chatId
							 toLanguage:language
								   tone:nil
							 completion:^(NSString *text, NSArray *entities, NSString *errorMessage) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf || TGTranslationResponseIsStale(strongSelf.translationsPending, key, generation))
									 return;
								 [strongSelf.translationsPending removeObjectForKey:key];
								 if (!text.length) {
									 if ([strongSelf aiPremiumRequiredFor:errorMessage])
										 [strongSelf showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
													message:TGStr_TextProcessing_LimitToast_Text()];
									 else
										 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotTranslateMessage()];
									 return;
								 }
								 strongSelf.translations[key] = text;
								 if (entities.count)
									 strongSelf.translationEntities[key] = entities;
								 else
									 [strongSelf.translationEntities removeObjectForKey:key];
								 [strongSelf tg_invalidateLayoutForMessageId:messageId];
								 [strongSelf.table reloadData];
							 }];
}

- (void)autoTranslateMessagesIfNeeded:(NSArray *)messages {
	if (!self.chatId || ![TGProfileService isChatTranslatable:self.chatId])
		return;

	for (TGMessagePresentation *m in messages) {
		if (!m.flat)
			continue;
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId || !messageId.longLongValue)
			continue;
		if (self.translations[messageId] || self.translationsPending[messageId])
			continue;
		if (![self originalTextOf:m].length)
			continue;

		if (!self.autoTranslatedMessageIds)
			self.autoTranslatedMessageIds = [NSMutableSet set];
		[self.autoTranslatedMessageIds addObject:messageId];
		[self translateMessage:messageId.longLongValue];
	}
}

- (void)revertAutoTranslatedMessages {
	if (!self.autoTranslatedMessageIds.count)
		return;

	NSSet *reverting = [self.autoTranslatedMessageIds copy];
	[self.autoTranslatedMessageIds removeAllObjects];
	for (NSNumber *messageId in reverting) {
		if (!self.translations[messageId])
			continue;
		[self.translations removeObjectForKey:messageId];
		[self.translationEntities removeObjectForKey:messageId];
		[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
	[self.table reloadData];
}

- (void)summarizeMessage:(int64_t)messageId {
	if (self.aiSummaries[@(messageId)]) {
		[self.aiSummaries removeObjectForKey:@(messageId)];
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGMessageService summarizeMessage:messageId
						 inChat:self.chatId
		translateToLanguageCode:@""
						   tone:@""
					 completion:^(NSString *text, NSString *errorMessage) {
						 TGChatViewController *strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 if (!text.length) {
							 if ([strongSelf aiPremiumRequiredFor:errorMessage])
								 [strongSelf showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
											message:TGStr_TextProcessing_LimitToast_Text()];
							 else
								 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotSummarizeMessage()];
							 return;
						 }
						 strongSelf.aiSummaries[@(messageId)] = text;
						 [strongSelf tg_invalidateLayoutForMessageId:messageId];
						 [strongSelf.table reloadData];
					 }];
}

- (BOOL)aiPremiumRequiredFor:(NSString *)errorMessage {
	return [errorMessage rangeOfString:@"PREMIUM" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId {
	[self reportMessages:messageIds optionId:optionId text:@""];
}

- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId text:(NSString *)text {
	__weak typeof(self) weakSelf = self;
	[TGMessageService reportChatWithChatId:self.chatId
								  optionId:optionId
								messageIds:messageIds
									  text:text
								completion:^(TDReportChatResult *result, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error != nil || result == nil) {
				[strongSelf showAlertTitle:@"" message:TGStr_Report_Failed()];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultOptionRequired.class]) {
				TDReportChatResultOptionRequired *required = (TDReportChatResultOptionRequired *)result;
				if (!required.options.count) {
					[strongSelf showAlertTitle:@"" message:TGStr_Report_Failed()];
					return;
				}
				strongSelf.reportMessageIds = messageIds;
				strongSelf.reportOptions = required.options;
				__weak typeof(strongSelf) weakReportSelf = strongSelf;
				NSMutableArray *actions = [NSMutableArray array];
				for (TDReportOption *option in strongSelf.reportOptions)
					[actions addObject:[TGActionSheetAction actionWithTitle:option.text handler:^{
						TGChatViewController *reportSelf = weakReportSelf;
						[reportSelf reportMessages:reportSelf.reportMessageIds optionId:option.identifier];
					}]];
				TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:required.title actions:actions actionBlock:nil target:nil];
				UIView *anchor = [strongSelf bubbleViewForMessageId:[messageIds.firstObject longLongValue]];
				[sheet tg_showFromRect:anchor.bounds inView:anchor];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultTextRequired.class]) {
				TDReportChatResultTextRequired *required = (TDReportChatResultTextRequired *)result;
				strongSelf.reportMessageIds = messageIds;
				strongSelf.reportTextOptionId = required.optionId;
				strongSelf.reportTextOptional = required.isOptional;
				__weak typeof(strongSelf) weakReportSelf = strongSelf;
				__block __weak TGAlertView *weakAsk = nil;
				TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_ReportPeer_Report()
					message:TGStr_ShareMenu_Comment()
					cancelButtonTitle:(strongSelf.reportTextOptional ? TGStr_PhotoEditor_Skip() : TGStr_Common_Cancel())
					okButtonTitle:TGStr_MediaPicker_Send()
					completionBlock:^(bool okButtonPressed) {
						TGChatViewController *reportSelf = weakReportSelf;
						if (!reportSelf || (!okButtonPressed && !reportSelf.reportTextOptional))
							return;
						NSString *text = okButtonPressed ? [weakAsk textFieldAtIndex:0].text : @"";
						[reportSelf reportMessages:reportSelf.reportMessageIds optionId:reportSelf.reportTextOptionId text:text];
					}];
				weakAsk = ask;
				if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
					ask.alertViewStyle = UIAlertViewStylePlainTextInput;
				[ask show];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultMessagesRequired.class]) {
				strongSelf.reportSelectionOptionId = optionId;
				[TGSnackbar showInView:strongSelf.view
								   text:TGStr_Report_SelectMessages()
								seconds:3
							   onCommit:nil];
				[strongSelf beginSelectionWithMessage:[messageIds.firstObject longLongValue]];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultOk.class]) {
				[strongSelf showAlertTitle:@"" message:TGStr_Report_Succeed()];
				return;
			}
			[strongSelf showAlertTitle:@"" message:TGStr_Report_Failed()];
		}];
}

@end
