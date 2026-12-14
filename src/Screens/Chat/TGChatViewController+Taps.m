#import "TGChatViewController.h"
#import "TGFailedMessageTitle.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGChatViewControllerInternal.h"
#import "TGLinkPreviewPresentation.h"
#import "TGClient.h"
#import "TGMessageService.h"
#import "UIImage+WebP.h"
#import "TGLazyFramework.h"
#import "TGLottieView.h"
#import "TGMessageService.h"
#import "TGClient+Messages.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Premium.h"
#import "TGPremiumService.h"
#import "TGPremiumDerivation.h"
#import "TGDateUtils.h"
#import "TGContactsService.h"
#import "TGProfileViewController.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGClient+Notifications.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGFlattenContext.h"
#import "TGFileDownloadService.h"
#import "TGUserDisplayNameStore.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageRowCell.h"
#import "TGChatMessageLayout.h"
#import "TGImageDecode.h"
#import "TGMosaicLayout.h"
#import "TGCallViewController.h"
#import "TGActionSheet.h"
#import "TGMediaFullscreenController.h"
#import "TGMusicPlayer.h"
#import "TGStarsViewController.h"
#import "TGPremiumViewController.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import "TGChatService.h"

@implementation TGChatViewController (Taps)

- (void)simulateTapOnRow:(NSInteger)row {
	TGMessagePresentation *tapped = [self messageAtRow:row];
	if (!tapped) {
		NSLog(@"tap: row %ld out of range (%ld)",
			(long)row, (long)[self displayRowCount]);
		return;
	}
	NSLog(@"tap: row %ld, kind %ld", (long)row, (long)tapped.kind);
	[self tableView:self.table
		didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]];
}

- (void)simulateTapOnDayPlate {
	for (UITableViewCell *visible in [self.table visibleCells]) {
		if (![visible isKindOfClass:TGMessageRowCell.class])
			continue;
		TGMessageRowCell *cell = (TGMessageRowCell *)visible;
		if (cell.dayHit.hidden)
			continue;
		NSLog(@"dayplate: tapping %@", cell.dayLabel.text);
		[cell.dayHit sendActionsForControlEvents:UIControlEventTouchUpInside];
		return;
	}
	NSLog(@"dayplate: no day header on screen");
}

- (void)openPhotoMessage:(TGMessagePresentation *)m {
	NSNumber *fileId = [TGMessageMedia mediaOf:m.message].thumbnailFileId;
	if (!fileId)
		return;
	[self.photoFilesFailed removeObject:fileId];
	[self.photoFilesCancelled removeObject:fileId];
	[self showGalleryForMessage:m];
}

- (void)playMovieMessage:(TGMessagePresentation *)m {
	NSNumber *docId = [TGMessageMedia mediaOf:m.message].fileId;
	if (!docId)
		return;
	[self beginDownloadHUDForFile:[docId longLongValue]];
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[docId longLongValue] completion:^(NSString *path) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf endDownloadHUDForFile:[docId longLongValue]];
		if (!path)
			return;
		[strongSelf autosaveMessageIfNeeded:m];
		MPMoviePlayerViewController *player = [[TGMPClass(MPMoviePlayerViewController) alloc]
			initWithContentURL:[NSURL fileURLWithPath:path]];
		[strongSelf presentMoviePlayerViewControllerAnimated:player];
	}];
}

- (BOOL)revealMediaSpoilerIfActiveForMessage:(TGMessagePresentation *)m row:(NSInteger)row {
	if (![self mediaSpoilerActiveForMessage:m])
		return NO;
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (!messageId)
		return NO;
	[self.revealedMediaSpoilers addObject:messageId];
	[self reloadRow:row];
	return YES;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:NO];
	TGMessagePresentation *m = [self messageAtRow:indexPath.row];
	if (!m)
		return;
	TDMessageContentKind kind = m.kind;

	if (self.selecting) {
		[self toggleSelectionOfRow:indexPath.row];
		return;
	}

	if ([self handleRichTapInRow:indexPath.row])
		return;

	if ([self revealMediaSpoilerIfActiveForMessage:m row:indexPath.row])
		return;

	if (m.message.isOutgoing &&
		[self canResendMessage:m] &&
		[m.messageId isKindOfClass:NSNumber.class]) {
		[self offerResendOfMessage:m.message.identifier];
		return;
	}

	switch (kind) {
		case TDMessageContentKindMessagePinMessage:
			[self jumpToPinnedMessageBehind:m];
			return;
		case TDMessageContentKindMessageChatSetBackground:
			if ([self wallpaperRevertTargetFor:m]) {
				[self offerWallpaperRevertForMessage:m];
				return;
			}
			break;
		case TDMessageContentKindMessagePremiumGiftCode:
			if (m.giftCode.length) {
				TGPremiumViewController *premium = [[TGPremiumViewController alloc] init];
				[self.navigationController pushViewController:premium animated:YES];
				[premium checkCode:m.giftCode];
				return;
			}
			break;
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayWinners:
			if ([m.messageId isKindOfClass:NSNumber.class]) {
				[self showGiveawayStatusForMessage:m];
				return;
			}
			break;
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotInvite:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageTonConnectRequest:
		case TDMessageContentKindMessageTonWalletTransfer:
		case TDMessageContentKindMessageUnpaidMessagesAllowedByLink:
		case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
		case TDMessageContentKindMessageWidget:
			break;
	}

	NSTimeInterval offset = [self mediaTimestampInMessage:m];
	if (offset >= 0 && [self openMediaTimestamp:offset forRow:indexPath.row])
		return;

	switch (kind) {
		case TDMessageContentKindMessageCall:
			if (!self.group) {
				[self confirmCallBackWithVideo:((TDMessageCall *)m.message.content).isVideo];
				return;
			}
			break;
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessageChecklist:
			return;
		case TDMessageContentKindMessageRichMessage:
			[self openRichMessage:m];
			return;
		case TDMessageContentKindMessageSticker: {
			int64_t stickerSetId = [TGMessageMedia mediaOf:m.message].stickerSetId;
			if (stickerSetId != 0) {
				[self openStickerSetWithId:stickerSetId];
				return;
			}
			break;
		}
		case TDMessageContentKindMessageInvoice:
			if ([m.messageId isKindOfClass:NSNumber.class]) {
				int64_t messageId = m.message.identifier;
				if ([m.message.content isKindOfClass:TDMessageInvoice.class] &&
					((TDMessageInvoice *)m.message.content).receiptMessageId != 0)
					[TGStarsViewController presentReceiptForMessage:messageId chat:self.chatId fromViewController:self];
				else
					[TGStarsViewController presentInvoiceForMessage:messageId chat:self.chatId fromViewController:self];
				return;
			}
			break;
		case TDMessageContentKindMessagePaidMedia:
			if ([m.messageId isKindOfClass:NSNumber.class] && !TGMessagePaidMediaUnlocked(m.message.content)) {
				int64_t paidMessageId = m.message.identifier;
				int64_t stars = ((TDMessagePaidMedia *)m.message.content).starCount;
				[TGStarsViewController
					presentPaidMediaUnlockForMessage:paidMessageId
												chat:self.chatId
										   starCount:stars
								  fromViewController:self];
				return;
			}
			break;
		case TDMessageContentKindMessagePhoto:
			if ([m.messageId isKindOfClass:NSNumber.class])
				[TGMessageService openMessageContentWithChatId:self.chatId messageId:m.message.identifier completion:nil];
			[self openPhotoMessage:m];
			return;
		case TDMessageContentKindMessageVideo:
			if ([m.messageId isKindOfClass:NSNumber.class])
				[TGMessageService openMessageContentWithChatId:self.chatId messageId:m.message.identifier completion:nil];
			[self playMovieMessage:m];
			return;
		case TDMessageContentKindMessageAnimation:
			[self playMovieMessage:m];
			return;
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageAudio:
			if ([m.messageId isKindOfClass:NSNumber.class])
				[TGMessageService openMessageContentWithChatId:self.chatId messageId:m.message.identifier completion:nil];
			[self playAudioMessage:m fromSeconds:0];
			return;
		case TDMessageContentKindMessageVideoNote: {
			if ([m.messageId isKindOfClass:NSNumber.class])
				[TGMessageService openMessageContentWithChatId:self.chatId messageId:m.message.identifier completion:nil];
			NSNumber *docId = [TGMessageMedia mediaOf:m.message].fileId;
			if (!docId)
				return;
			[self beginDownloadHUDForFile:[docId longLongValue]];
			NSInteger videoNoteRow = indexPath.row;
			__weak typeof(self) weakSelf = self;
			[TGFileDownloadService downloadFile:[docId longLongValue] completion:^(NSString *path) {
				TGChatViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf endDownloadHUDForFile:[docId longLongValue]];
				if (path)
					[strongSelf playVideoNoteAtPath:path row:videoNoteRow];
			}];
			return;
		}
		case TDMessageContentKindMessageDocument:
			[self tapDocumentMessage:m indexPath:indexPath];
			return;
		case TDMessageContentKindMessageContact: {
			int64_t contactId = ((TDMessageContact *)m.message.content).contact.userId;
			if (contactId != 0) {
				[self openProfileForUserId:contactId];
				return;
			}
			NSString *phone = [self contactPhoneFor:m];
			if (!phone.length)
				return;
			CGRect rowRect = [self.table rectForRowAtIndexPath:indexPath];
			CGPoint where = [self.table convertPoint:CGPointMake(CGRectGetMidX(rowRect), CGRectGetMidY(rowRect))
											   toView:self.view];
			[self showPhoneMenuFor:phone atPoint:where
						 firstName:((TDMessageContact *)m.message.content).contact.firstName
						  lastName:((TDMessageContact *)m.message.content).contact.lastName];
			return;
		}
		case TDMessageContentKindMessageText:
			if ([m.messageId isKindOfClass:NSNumber.class] && [self largeEmojiCountFor:m] > 0) {
				[self playAnimatedEmojiEffectFor:m.message.identifier];
				return;
			}
			[self openLinkInMessage:m];
			return;
		case TDMessageContentKindMessageAnimatedEmoji:
			if ([m.messageId isKindOfClass:NSNumber.class] && [self largeEmojiCountFor:m] > 0) {
				[self playAnimatedEmojiEffectFor:m.message.identifier];
				return;
			}
			break;
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageBotInvite:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageTonConnectRequest:
		case TDMessageContentKindMessageTonWalletTransfer:
		case TDMessageContentKindMessageUnpaidMessagesAllowedByLink:
		case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessageWebAppDataSent:
		case TDMessageContentKindMessageWidget:
			break;
	}

	[self tapFellThroughOnMessage:m];
}

- (void)tapDocumentMessage:(TGMessagePresentation *)m indexPath:(NSIndexPath *)indexPath {
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSNumber *docId = media.fileId;
	if (!docId)
		return;
	NSNumber *documentMessageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (!documentMessageId)
		return;
	NSString *name = media.fileName.length ? media.fileName : @"file";
	NSDictionary *state = [self fileStateFor:m];

	if ([state[@"active"] boolValue] && ![state[@"local"] boolValue]) {
		[self.filesBeingFetched removeObject:docId];
		[TGFileDownloadService cancelDownloadOfFile:[docId longLongValue]
									  onlyIfPending:NO];
		[self refreshFileStatusForFile:docId];
		return;
	}

	[self.filesBeingFetched addObject:docId];
	[self refreshFileStatusForFile:docId];
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[docId longLongValue] completion:^(NSString *path) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.filesBeingFetched removeObject:docId];
		[strongSelf refreshFileStatusForFile:docId];
		if (!path)
			return;
		[TGMessageService messagePropertiesWithChatId:strongSelf.chatId
											messageId:documentMessageId.longLongValue
										   completion:^(TDMessageProperties *properties, TDError *error) {
			TGChatViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (error != nil || !properties.canBeSaved) {
				[TGSnackbar showInView:innerSelf.view
								   text:TGStr_Toast_SavingContentRestricted()
								seconds:3 onCommit:nil];
				return;
			}
			NSString *documents = [NSSearchPathForDirectoriesInDomains(
				NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
			NSString *savedName = name.lastPathComponent;
			NSString *docExtension = media.fileExtension;
			if (docExtension.length && [[savedName pathExtension] length] == 0)
				savedName = [savedName stringByAppendingPathExtension:docExtension];
			NSString *saved = [documents stringByAppendingPathComponent:savedName];
			NSFileManager *files = [NSFileManager defaultManager];
			[files removeItemAtPath:saved error:nil];
			NSError *copyError = nil;
			[files copyItemAtPath:path toPath:saved error:&copyError];
			if (copyError)
				return;
			if ([innerSelf offerOpenInForFileAtPath:saved fromRow:indexPath.row])
				return;
			[innerSelf showAlertTitle:name message:TGStr_WebApp_Download_SavedToFiles()];
		}];
	}];
}

- (void)tapFellThroughOnMessage:(TGMessagePresentation *)m {
	NSNumber *replyTo = m.replyId;
	int64_t replyChatId = m.replyChatId;
	if (replyTo && (!replyChatId || replyChatId == self.chatId) &&
		[self scrollToMessageId:replyTo.longLongValue])
		return;
	[self touchedMessageBackground];
}

- (void)jumpToPinnedMessageBehind:(TGMessagePresentation *)m {
	NSNumber *replyTo = m.replyId;
	int64_t replyChatId = m.replyChatId;
	if (replyTo && (!replyChatId || replyChatId == self.chatId) &&
		[self scrollToMessageId:replyTo.longLongValue])
		return;
	if (![m.messageId isKindOfClass:NSNumber.class]) {
		[self touchedMessageBackground];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGMessageService repliedMessageWithChatId:self.chatId
									  messageId:m.message.identifier
									 completion:^(TDMessage *replied, TDError *error) {
										 TGChatViewController *strongSelf = weakSelf;
										 if (!strongSelf)
											 return;
										 if (error || !replied || ![strongSelf scrollToMessageId:replied.identifier])
											 [strongSelf showAlertTitle:@"" message:TGStr_Conversation_MessageDoesntExist()];
									 }];
}

- (void)playAudioMessage:(TGMessagePresentation *)m fromSeconds:(NSTimeInterval)seconds {
	[[TGMusicPlayer shared] playMessage:m.flat
								 inChat:self.chatId
							  chatTitle:self.chatTitle
							fromSeconds:seconds];
}

- (void)confirmCallBackWithVideo:(BOOL)video {
	if (!self.chatId || self.group)
		return;

	NSString *shown = self.chatTitle.length ? self.chatTitle
											: TGStr_User_DeletedAccount();
	NSString *callTitle = video ? TGStr_ContactList_Context_VideoCall()
								: TGStr_Conversation_Call();
	NSArray *actions = @[ [[TGActionSheetAction alloc] initWithTitle:callTitle action:@"call"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel()
											action:@"cancel"
											  type:TGActionSheetActionTypeCancel] ];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_NewCall_ActionCallSingle(shown)
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGChatViewController *strongSelf = weakSelf;
			  if (!strongSelf || ![action isEqualToString:@"call"])
				  return;
			  [TGCallViewController presentForUserId:strongSelf.chatId
												name:strongSelf.chatTitle
											outgoing:YES
											   video:video];
		  }
			   target:self];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

@end
