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
	NSLog(@"tap: row %ld, kind %@", (long)row, tapped.kind);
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
	NSString *kind = m.kind;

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

	if ([kind isEqualToString:@"messagePinMessage"]) {
		[self jumpToPinnedMessageBehind:m];
		return;
	}

	if ([kind isEqualToString:@"messageChatSetBackground"] &&
			[self wallpaperRevertTargetFor:m]) {
		[self offerWallpaperRevertForMessage:m];
		return;
	}

	if ([kind isEqualToString:@"messagePremiumGiftCode"] &&
			m.giftCode.length) {
		TGPremiumViewController *premium = [[TGPremiumViewController alloc] init];
		[self.navigationController pushViewController:premium animated:YES];
		[premium checkCode:m.giftCode];
		return;
	}

	if (([kind isEqualToString:@"messageGiveaway"] || [kind isEqualToString:@"messageGiveawayWinners"]) &&
			[m.messageId isKindOfClass:NSNumber.class]) {
		[self showGiveawayStatusForMessage:m];
		return;
	}

	NSTimeInterval offset = [self mediaTimestampInMessage:m];
	if (offset >= 0 && [self openMediaTimestamp:offset forRow:indexPath.row])
		return;

	if ([kind isEqualToString:@"messageCall"] && !self.group) {
		[self confirmCallBackWithVideo:((TDMessageCall *)m.message.content).isVideo];
		return;
	}

	if ([kind isEqualToString:@"messagePoll"] || [kind isEqualToString:@"messageChecklist"])
		return;

	if ([kind isEqualToString:@"messageRichMessage"]) {
		[self openRichMessage:m];
		return;
	}

	int64_t stickerSetId = [TGMessageMedia mediaOf:m.message].stickerSetId;
	if ([kind isEqualToString:@"messageSticker"] && stickerSetId != 0) {
		[self openStickerSetWithId:stickerSetId];
		return;
	}

	if ([kind isEqualToString:@"messageInvoice"] && [m.messageId isKindOfClass:NSNumber.class]) {
		int64_t messageId = m.message.identifier;
		if ([m.message.content isKindOfClass:TDMessageInvoice.class] &&
			((TDMessageInvoice *)m.message.content).receiptMessageId != 0)
			[TGStarsViewController presentReceiptForMessage:messageId chat:self.chatId fromViewController:self];
		else
			[TGStarsViewController presentInvoiceForMessage:messageId chat:self.chatId fromViewController:self];
		return;
	}

	if ([kind isEqualToString:@"messagePaidMedia"] && [m.messageId isKindOfClass:NSNumber.class] && !TGMessagePaidMediaUnlocked(m.message.content)) {
		int64_t paidMessageId = m.message.identifier;
		int64_t stars = ((TDMessagePaidMedia *)m.message.content).starCount;
		[TGStarsViewController
			presentPaidMediaUnlockForMessage:paidMessageId
										chat:self.chatId
								   starCount:stars
						  fromViewController:self];
		return;
	}

	if ([kind isEqualToString:@"messageVoiceNote"] || [kind isEqualToString:@"messageAudio"] ||
		[kind isEqualToString:@"messageVideoNote"] || [kind isEqualToString:@"messageVideo"] ||
		[kind isEqualToString:@"messagePhoto"]) {
		if ([m.messageId isKindOfClass:NSNumber.class])
			[TGMessageService openMessageContentWithChatId:self.chatId messageId:m.message.identifier completion:nil];
	}

	if ([m.messageId isKindOfClass:NSNumber.class] && [self largeEmojiCountFor:m] > 0) {
		[self playAnimatedEmojiEffectFor:m.message.identifier];
		return;
	}

	if ([kind isEqualToString:@"messageDocument"]) {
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

	if ([kind isEqualToString:@"messageVideoNote"]) {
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

	if ([kind isEqualToString:@"messageVideo"] ||
		[kind isEqualToString:@"messageAnimation"]) {
		[self playMovieMessage:m];
		return;
	}

	if ([kind isEqualToString:@"messageVoiceNote"] ||
		[kind isEqualToString:@"messageAudio"]) {
		[self playAudioMessage:m fromSeconds:0];
		return;
	}

	if ([kind isEqualToString:@"messageContact"]) {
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

	if ([kind isEqualToString:@"messageText"]) {
		[self openLinkInMessage:m];
		return;
	}

	if ([kind isEqualToString:@"messagePhoto"]) {
		[self openPhotoMessage:m];
		return;
	}

	[self tapFellThroughOnMessage:m];
}

- (BOOL)offerOpenInForFileAtPath:(NSString *)path fromRow:(NSInteger)row {
	if (!path.length || !self.view.window)
		return NO;
	UIDocumentInteractionController *interaction = [UIDocumentInteractionController
		interactionControllerWithURL:[NSURL fileURLWithPath:path]];
	if (!interaction)
		return NO;
	interaction.delegate = self;

	CGRect rect = self.view.bounds;
	if (row >= 0 && row < [self displayRowCount])
		rect = [self.table convertRect:[self.table rectForRowAtIndexPath:
											   [NSIndexPath indexPathForRow:row inSection:0]]
								toView:self.view];

	self.documentInteraction = interaction;
	if ([interaction presentOpenInMenuFromRect:rect inView:self.view animated:YES])
		return YES;
	self.documentInteraction = nil;
	return NO;
}

- (void)documentInteractionControllerDidDismissOpenInMenu:
	(UIDocumentInteractionController *)controller {
	if (self.documentInteraction == controller)
		self.documentInteraction = nil;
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

- (void)offerResendOfMessage:(int64_t)messageId {
	self.failedMessageId = messageId;
	NSInteger row = [self rowForMessageId:messageId];
	TGMessagePresentation *found = (row != NSNotFound) ? [self messageAtRow:row] : nil;
	NSString *title = TGFailedMessageTitle(found.sendErrorMessage);
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:title
					  delegate:self
				   otherTitles:@[ TGStr_Conversation_MessageDialogRetry(), TGStr_Common_Delete() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kFailedMessageSheetTag;
	CGRect anchorRect = (row != NSNotFound)
		? [self.table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]]
		: self.table.bounds;
	[sheet tg_showFromRect:anchorRect inView:self.table];
}

- (void)runFailedMessageOption:(NSString *)chosen {
	int64_t messageId = self.failedMessageId;
	self.failedMessageId = 0;
	if (!messageId)
		return;

	if ([chosen isEqualToString:TGStr_Common_Delete()]) {
		NSInteger row = [self rowForMessageId:messageId];
		TGMessagePresentation *found = (row != NSNotFound) ? [self messageAtRow:row] : nil;
		if (found)
			[self deleteMessage:found forEveryone:NO];
		return;
	}
	if (![chosen isEqualToString:TGStr_Conversation_MessageDialogRetry()])
		return;

	NSInteger row = [self rowForMessageId:messageId];
	TGMessagePresentation *found = (row != NSNotFound) ? [self messageAtRow:row] : nil;
	if (found.needAnotherReplyQuote) {
		[self presentQuoteOutdatedAlertForMessageIds:@[ @(messageId) ]];
		return;
	}
	BOOL dropQuote = found.needDropReply;
	int64_t paidStarCount = found.requiredPaidMessageStarCount;

	__weak typeof(self) weakSelf = self;
	[TGMessageService resendMessagesWithChatId:self.chatId
									messageIds:@[ @(messageId) ]
									 dropQuote:dropQuote
								 paidStarCount:paidStarCount
									completion:^(__unused TDMessages *messages, TDError *error) {
										TGChatViewController *strongSelf = weakSelf;
										if (!strongSelf)
											return;
										if (error) {
											[TGSnackbar showInView:strongSelf.view text:TGStr_Toast_CouldNotSendMessage() seconds:3 onCommit:nil];
											return;
										}
										[strongSelf.sendStates removeObjectForKey:@(messageId)];
										[strongSelf.sendStatesRequested removeObject:@(messageId)];
										[strongSelf reload];
									}];
}

- (void)presentAnimatedEmojiLottieEffectAtPath:(NSString *)path {
	TGLottieView *effect = [[TGLottieView alloc] initWithFrame:CGRectMake(0, 0, 220, 220)];
	effect.center = CGPointMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds));
	effect.userInteractionEnabled = NO;
	effect.loopEnabled = NO;
	if (![effect loadTGSFile:path])
		return;
	[self.view addSubview:effect];
	[effect play];
	[UIView animateWithDuration:0.3 delay:2.3 options:0 animations:^{
		effect.alpha = 0.0f;
	} completion:^(BOOL finished) {
		[effect stop];
		[effect removeFromSuperview];
	}];
}

- (void)presentAnimatedEmojiStaticEffectAtPath:(NSString *)path {
	dispatch_async(TGImageDecodeQueue(), ^{
		UIImage *sticker = [UIImage imageWithContentsOfFile:path];
		if (!sticker && [path.pathExtension.lowercaseString isEqualToString:@"webp"])
			sticker = [UIImage convertFromWebP:path compressedData:nil error:nil];
		if (!sticker)
			return;
		UIImage *resized = TGImageDrawnAtPointSize(sticker, CGSizeMake(140, 140));
		dispatch_async(dispatch_get_main_queue(), ^{
			UIImageView *effect = [[UIImageView alloc] initWithImage:resized];
			effect.frame = CGRectMake(0, 0, 140, 140);
			effect.center = CGPointMake(CGRectGetMidX(self.view.bounds),
				CGRectGetMidY(self.view.bounds));
			effect.userInteractionEnabled = NO;
			[self.view addSubview:effect];
			[UIView animateWithDuration:0.9 animations:^{
				effect.alpha = 0.0f;
			} completion:^(BOOL finished) {
				[effect removeFromSuperview];
			}];
		});
	});
}

- (void)playAnimatedEmojiSticker:(long long)stickerFileId animated:(BOOL)isAnimated {
	if (stickerFileId <= 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:stickerFileId completion:^(NSString *path) {
		TGChatViewController *innerSelf = weakSelf;
		if (!innerSelf || !path.length)
			return;
		if (isAnimated) {
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatViewController *host = weakSelf;
				[host presentAnimatedEmojiLottieEffectAtPath:path];
			});
			return;
		}
		[innerSelf presentAnimatedEmojiStaticEffectAtPath:path];
	}];
}

- (void)installAnimatedEmojiHandler {
	if (self.animatedEmojiObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.animatedEmojiObserverToken = [TGAnimatedEmojiClicked
		observeOnMainQueue:^(TGAnimatedEmojiClickedPayload *payload) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		[strongSelf playAnimatedEmojiSticker:payload.stickerFileId animated:payload.isAnimated];
	}];
}

- (void)playAnimatedEmojiEffectFor:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	[TGMessageService clickAnimatedEmojiMessageWithChatId:self.chatId messageId:messageId completion:^(TDSticker *sticker, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		[strongSelf playAnimatedEmojiSticker:sticker.sticker.identifier
									animated:sticker.format.kind == TDStickerFormatKindStickerFormatTgs];
	}];
}

- (void)playAudioMessage:(TGMessagePresentation *)m fromSeconds:(NSTimeInterval)seconds {
	[[TGMusicPlayer shared] playMessage:m.flat
								 inChat:self.chatId
							  chatTitle:self.chatTitle
							fromSeconds:seconds];
}

- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error
				 contextInfo:(void *)contextInfo {
	if (error) {
		[self showAlertTitle:@"" message:TGStr_Toast_CouldNotSaveMedia()];
		return;
	}
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:TGStr_WebApp_Download_SavedToPhotos()
		delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)showAlertTitle:(NSString *)title message:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:title
						 message:message
		delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

static NSString *TGChatGiveawayShortDate(NSTimeInterval seconds) {
	if (seconds <= 0)
		return @"";
	return [TGDateUtils stringForFullDate:(int)seconds];
}

static NSString *TGChatGiveawayOngoingStatusText(int64_t chatId, TDGiveawayInfoOngoing *running) {
	TDGiveawayParticipantStatus *status = running.status;
	NSString *tag = TGPremiumTag(status.typeName, @"giveawayParticipantStatus");
	NSString *channelTitle = [TGChatService titleForChatId:chatId];
	int32_t joinedChatDate = 0;
	int64_t adminChatId = 0;
	if ([status isKindOfClass:[TDGiveawayParticipantStatusAlreadyWasMember class]])
		joinedChatDate = ((TDGiveawayParticipantStatusAlreadyWasMember *)status).joinedChatDate;
	else if ([status isKindOfClass:[TDGiveawayParticipantStatusAdministrator class]])
		adminChatId = ((TDGiveawayParticipantStatusAdministrator *)status).chatId;
	NSString *statusText;
	if ([tag isEqualToString:@"alreadyWasMember"]) {
		statusText = TGStr_Chat_Giveaway_Info_NotAllowedJoinedEarly(TGChatGiveawayShortDate(joinedChatDate));
	} else if ([tag isEqualToString:@"administrator"]) {
		NSString *adminChatTitle = adminChatId ? [TGChatService titleForChatId:adminChatId] : channelTitle;
		if (!adminChatTitle.length)
			return nil;
		statusText = TGStr_Chat_Giveaway_Info_NotAllowedAdmin(adminChatTitle);
	} else if ([tag isEqualToString:@"disallowedCountry"]) {
		statusText = TGStr_Chat_Giveaway_Info_NotAllowedCountry();
	} else {
		if (!channelTitle.length)
			return nil;
		statusText = TGStr_Chat_Giveaway_Info_Participating(channelTitle);
	}
	if (running.isEnded)
		statusText = [statusText stringByAppendingFormat:@" %@", TGStr_Chat_Giveaway_Info_AlmostOver()];
	return statusText;
}

static NSString *TGChatGiveawayCompletedStatusText(TDGiveawayInfoCompleted *finished) {
	BOOL winner = finished.isWinner;
	BOOL refunded = finished.wasRefunded;
	NSString *giftCode = finished.giftCode;
	long long wonStars = finished.wonStarCount;
	NSString *statusText = TGStr_Chat_Giveaway_Info_DidntWin();
	if (refunded) {
		statusText = TGStr_Chat_Giveaway_Info_Refunded();
	} else if (winner && giftCode.length) {
		statusText = TGStr_Chat_Giveaway_Info_Won(TGStr_Chat_Giveaway_Info_ViewPrize());
	} else if (winner && wonStars > 0) {
		NSString *starsWord = TGStr_Chat_Giveaway_Info_Stars_Stars((NSInteger)wonStars);
		statusText = TGStr_Chat_Giveaway_Info_Won(starsWord);
	} else if (winner) {
		statusText = [TGStr_Chat_Giveaway_Info_Won(@"")
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	}
	return statusText;
}

static NSString *TGChatGiveawayStatusText(int64_t chatId, TDGiveawayInfo *info) {
	if ([info isKindOfClass:[TDGiveawayInfoOngoing class]])
		return TGChatGiveawayOngoingStatusText(chatId, (TDGiveawayInfoOngoing *)info);
	if ([info isKindOfClass:[TDGiveawayInfoCompleted class]])
		return TGChatGiveawayCompletedStatusText((TDGiveawayInfoCompleted *)info);
	return nil;
}

- (void)showGiveawayStatusForMessage:(TGMessagePresentation *)m {
	int64_t messageId = m.message.identifier;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGPremiumService giveawayInfoWithChatId:chatId messageId:messageId completion:^(TDGiveawayInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf showAlertTitle:(strongSelf.chatTitle.length ? strongSelf.chatTitle : TGStr_Message_Giveaway())
								message:TGFriendlyErrorText(error.message, TGStr_Premium_NoDetailsForThisGiveaway())];
			return;
		}
		NSString *status = TGChatGiveawayStatusText(chatId, info);
		[strongSelf showAlertTitle:(strongSelf.chatTitle.length ? strongSelf.chatTitle : TGStr_Message_Giveaway())
							message:(status.length ? status : TGStr_Premium_NoDetailsForThisGiveaway())];
	}];
}

- (void)showRecordingFailure {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:TGStr_Chat_CouldNotStartRecording()
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (NSDictionary *)galleryItemForMessage:(TGMessagePresentation *)m {
	NSString *kind = [m.kind isKindOfClass:NSString.class] ? m.kind : nil;
	BOOL isVideo = [kind isEqualToString:@"messageVideo"];
	if (!isVideo && ![kind isEqualToString:@"messagePhoto"])
		return nil;

	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSNumber *pictureId = media.thumbnailFileId;
	NSNumber *movieId = media.fileId;
	NSNumber *fullId = isVideo ? movieId : pictureId;
	if (!fullId || [fullId longLongValue] <= 0)
		return nil;

	NSNumber *thumbId = [self pictureFileIdFor:m] ?: (pictureId ?: fullId);
	NSString *caption = m.text;
	int64_t senderUserId = TGMessageSenderUserId(m);
	int64_t senderChatId = TGMessageSenderChatId(m);
	NSString *author = m.message.isOutgoing
		? nil
		: (senderUserId != 0
				  ? [TGUserDisplayNameStore nameForUserId:senderUserId]
				  : [TGChatService titleForChatId:senderChatId]);

	NSTimeInterval destructAt = m.destructAt;
	NSTimeInterval remainingDestructSeconds = TGRemainingSecondsUntilDestruct(destructAt,
		[NSDate timeIntervalSinceReferenceDate]);

	NSMutableDictionary *item = [NSMutableDictionary dictionaryWithDictionary:@{
		@"fullId" : fullId,
		@"thumbId" : thumbId,
		@"date" : m.date ?: @(0),
		@"messageId" : m.messageId ?: @(0),
		@"duration" : @(media.duration),
		@"isVideo" : @(isVideo),
		@"burns" : @([self messageBurnsOnOpening:m]),
		@"destructTimer" : @(TGMessageDestructTimer(m)),
		@"destructIn" : @(remainingDestructSeconds),
	}];
	if (caption)
		item[@"caption"] = caption;
	if (author)
		item[@"author"] = author;
	NSDictionary *minithumb = m.minithumbnail;
	if (minithumb)
		item[@"minithumb"] = minithumb;
	return item;
}

- (NSArray *)galleryItemsForMessageId:(int64_t)messageId index:(NSInteger *)index {
	NSMutableArray *items = [NSMutableArray array];
	if (index)
		*index = 0;

	for (TGMessagePresentation *m in self.messages) {
		if ([self messageBurnsOnOpening:m] && m.message.identifier != messageId)
			continue;
		NSDictionary *item = [self galleryItemForMessage:m];
		if (!item)
			continue;
		if (index && messageId != 0 && m.message.identifier == messageId)
			*index = (NSInteger)items.count;
		[items addObject:item];
	}
	return items;
}

- (void)showGalleryForMessage:(TGMessagePresentation *)m {
	NSInteger index = 0;
	NSArray *items = [self galleryItemsForMessageId:m.message.identifier index:&index];

	if (items.count == 0) {
		NSDictionary *only = [self galleryItemForMessage:m];
		if (!only)
			return;
		items = @[ only ];
		index = 0;
	}

	TGMediaFullscreenController *viewer = [[TGMediaFullscreenController alloc]
		initWithItems:items
				index:index];
	viewer.chatId = self.chatId;

	__weak typeof(self) weakSelf = self;
	viewer.onMessageDeleted = ^(int64_t deletedId) {
		[weakSelf dropMessageWithId:deletedId];
	};
	viewer.onShowInChat = ^(int64_t shownId) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![strongSelf scrollToMessageId:shownId])
			[strongSelf loadDeeperHistoryAndScrollTo:shownId];
	};
	viewer.onOpenStickerSet = ^(int64_t setId) {
		[weakSelf openStickerSetWithId:setId];
	};

	[self presentViewController:viewer animated:YES completion:nil];
}

- (void)showGalleryForLinkPreview:(TGLinkPreviewPresentation *)preview {
	NSNumber *fileId = preview.photoFileId;
	if (!fileId || [fileId longLongValue] <= 0)
		return;

	NSMutableDictionary *item = [NSMutableDictionary dictionaryWithDictionary:@{
		@"fullId" : fileId,
		@"thumbId" : fileId,
		@"date" : @(0),
		@"messageId" : @(0),
		@"duration" : @(0),
		@"isVideo" : @NO,
		@"burns" : @NO,
		@"destructTimer" : @0,
		@"destructIn" : @0,
	}];
	if (preview.title)
		item[@"caption"] = preview.title;

	TGMediaFullscreenController *viewer = [[TGMediaFullscreenController alloc]
		initWithItems:@[ item ]
				index:0];
	viewer.chatId = self.chatId;
	[self presentViewController:viewer animated:YES completion:nil];
}

- (void)dropMessageWithId:(int64_t)messageId {
	NSMutableArray *left = [NSMutableArray arrayWithCapacity:self.messages.count];
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.identifier == messageId)
			continue;
		[left addObject:m];
	}
	if (left.count == self.messages.count)
		return;
	self.messages = left;
	[self.table reloadData];
	[self updateEmptyState];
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

- (void)openProfileForUserId:(int64_t)userId {
	if (userId <= 0)
		return;
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	NSString *name = [TGContactsService nameForUserId:userId];
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUserId:userId completion:^(TDChat *chat, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:@""
							   message:TGStr_Resolve_ErrorNotFound()];
			return;
		}
		[TGProfileViewController showProfileForChatId:chat.identifier
											   userId:userId
												title:name.length ? name : TGStr_User_DeletedAccount()
										 inNavigation:navigation];
	}];
}

- (void)openForwardOriginUser:(int64_t)userId title:(NSString *)title {
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUserId:userId completion:^(TDChat *chat, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:@"" message:TGFriendlyErrorText(error.message, TGStr_Resolve_ErrorNotFound())];
			return;
		}
		[strongSelf openChatId:chat.identifier
				   title:(title.length ? title : TGStr_ChatList_UnnamedChat())
			isGroup:NO
			focusMessage:0];
	}];
}

- (void)openForwardOriginChat:(int64_t)chatId
						title:(NSString *)title
					  message:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	[TGChatService titleForChatId:chatId completion:^(NSString *name, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!name.length && !title.length) {
			[strongSelf showAlertTitle:@""
					   message:TGStr_Chat_ToastQuoteChatUnavailbalePrivateChat()];
			return;
		}
		[strongSelf openChatId:chatId
				   title:(name.length ? name : title)
			isGroup:YES
			focusMessage:messageId];
	}];
}

- (void)openCommentsForRow:(NSInteger)row {
	if (self.selecting)
		return;
	TGMessagePresentation *m = [self messageAtRow:row];
	int64_t messageId = m.message.identifier;
	if (!messageId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGMessageService messageThreadWithChatId:self.chatId
									messageId:messageId
								   completion:^(TDMessageThreadInfo *thread, TDError *error) {
									   TGChatViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   if (error != nil || thread == nil || thread.chatId == 0) {
										   [strongSelf showAlertTitle:@""
											   message:TGStr_Conversation_CommentsNoLongerAvailable()];
										   return;
									   }
									   TGChatViewController *controller = [[TGChatViewController alloc] init];
									   controller.chatId = thread.chatId;
									   controller.chatTitle = TGStr_Conversation_TitleNoComments();
									   controller.group = YES;
									   controller.threadId = thread.messageThreadId;
									   [strongSelf.navigationController pushViewController:controller animated:YES];
								   }];
}

- (void)openForwardOriginForRow:(NSInteger)row {
	if (self.selecting)
		return;
	TGMessagePresentation *m = [self messageAtRow:row];
	int64_t forwardChatId = m.forwardChatId;
	int64_t forwardMessageId = m.forwardMessageId;
	int64_t forwardUserId = m.forwardUserId;
	NSString *originTitle = forwardChatId
		? [TGChatService cachedTitleForChatId:forwardChatId]
		: nil;
	NSString *title = originTitle.length ? originTitle : m.forwardFrom;

	if (forwardChatId) {
		[self openForwardOriginChat:forwardChatId title:title message:forwardMessageId];
		return;
	}
	if (forwardUserId)
		[self openForwardOriginUser:forwardUserId title:title];
}

@end
