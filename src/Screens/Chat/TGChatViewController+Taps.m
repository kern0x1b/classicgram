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
#import "TGActionSheetIndexBuilder.h"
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

	if (kind == TDMessageContentKindMessagePinMessage) {
		[self jumpToPinnedMessageBehind:m];
		return;
	}

	if (kind == TDMessageContentKindMessageChatSetBackground &&
			[self wallpaperRevertTargetFor:m]) {
		[self offerWallpaperRevertForMessage:m];
		return;
	}

	if (kind == TDMessageContentKindMessagePremiumGiftCode &&
			m.giftCode.length) {
		TGPremiumViewController *premium = [[TGPremiumViewController alloc] init];
		[self.navigationController pushViewController:premium animated:YES];
		[premium checkCode:m.giftCode];
		return;
	}

	if ((kind == TDMessageContentKindMessageGiveaway || kind == TDMessageContentKindMessageGiveawayWinners) &&
			[m.messageId isKindOfClass:NSNumber.class]) {
		[self showGiveawayStatusForMessage:m];
		return;
	}

	NSTimeInterval offset = [self mediaTimestampInMessage:m];
	if (offset >= 0 && [self openMediaTimestamp:offset forRow:indexPath.row])
		return;

	if (kind == TDMessageContentKindMessageCall && !self.group) {
		[self confirmCallBackWithVideo:((TDMessageCall *)m.message.content).isVideo];
		return;
	}

	if (kind == TDMessageContentKindMessagePoll || kind == TDMessageContentKindMessageChecklist)
		return;

	if (kind == TDMessageContentKindMessageRichMessage) {
		[self openRichMessage:m];
		return;
	}

	int64_t stickerSetId = [TGMessageMedia mediaOf:m.message].stickerSetId;
	if (kind == TDMessageContentKindMessageSticker && stickerSetId != 0) {
		[self openStickerSetWithId:stickerSetId];
		return;
	}

	if (kind == TDMessageContentKindMessageInvoice && [m.messageId isKindOfClass:NSNumber.class]) {
		int64_t messageId = m.message.identifier;
		if ([m.message.content isKindOfClass:TDMessageInvoice.class] &&
			((TDMessageInvoice *)m.message.content).receiptMessageId != 0)
			[TGStarsViewController presentReceiptForMessage:messageId chat:self.chatId fromViewController:self];
		else
			[TGStarsViewController presentInvoiceForMessage:messageId chat:self.chatId fromViewController:self];
		return;
	}

	if (kind == TDMessageContentKindMessagePaidMedia && [m.messageId isKindOfClass:NSNumber.class] && !TGMessagePaidMediaUnlocked(m.message.content)) {
		int64_t paidMessageId = m.message.identifier;
		int64_t stars = ((TDMessagePaidMedia *)m.message.content).starCount;
		[TGStarsViewController
			presentPaidMediaUnlockForMessage:paidMessageId
										chat:self.chatId
								   starCount:stars
						  fromViewController:self];
		return;
	}

	if (kind == TDMessageContentKindMessageVoiceNote || kind == TDMessageContentKindMessageAudio ||
		kind == TDMessageContentKindMessageVideoNote || kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessagePhoto) {
		if ([m.messageId isKindOfClass:NSNumber.class])
			[TGMessageService openMessageContentWithChatId:self.chatId messageId:m.message.identifier completion:nil];
	}

	if ([m.messageId isKindOfClass:NSNumber.class] && [self largeEmojiCountFor:m] > 0) {
		[self playAnimatedEmojiEffectFor:m.message.identifier];
		return;
	}

	if (kind == TDMessageContentKindMessageDocument) {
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
				NSString *docExtension = [TGMessageMedia mediaOf:m.message].fileExtension;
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
		return;
	}

	if (kind == TDMessageContentKindMessageVideoNote) {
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

	if (kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageAnimation) {
		[self playMovieMessage:m];
		return;
	}

	if (kind == TDMessageContentKindMessageVoiceNote ||
		kind == TDMessageContentKindMessageAudio) {
		[self playAudioMessage:m fromSeconds:0];
		return;
	}

	if (kind == TDMessageContentKindMessageContact) {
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

	if (kind == TDMessageContentKindMessageText) {
		[self openLinkInMessage:m];
		return;
	}

	if (kind == TDMessageContentKindMessagePhoto) {
		[self openPhotoMessage:m];
		return;
	}

	[self tapFellThroughOnMessage:m];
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
