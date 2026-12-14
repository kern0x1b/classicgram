#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGClient+MessageContent.h"
#import "TGMessageService.h"
#import "TGClient+Premium.h"
#import "TGClient+SecretChats.h"
#import "TDReportOption.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAssetPicker.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGVideoCaptureViewController.h"
#import "TGStarsViewController.h"
#import "AppDelegate.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"

@implementation TGChatViewController (Attachments)

#pragma mark - attachments

const NSInteger kForwardSheetTag = 43;
const NSInteger kReportSheetTag = 44;
const NSInteger kSelectionDeleteSheetTag = 48;
const NSInteger kLinkSheetTag = 49;
const NSInteger kReportTextAlertTag = 61;
const NSInteger kJoinLinkAlertTag = 63;
const NSInteger kModerationSheetTag = 50;
const NSInteger kLocationSheetTag = 52;
const NSInteger kTextToolsSheetTag = 54;
const NSInteger kPinnedSheetTag = 55;
const NSInteger kSelectionMoreSheetTag = 57;
const NSInteger kVenueTitleAlertTag = 64;
const NSInteger kVenueAddressAlertTag = 65;
const NSInteger kChecklistAddAlertTag = 69;
const NSInteger kAddLanguagePackAlertTag = 116;
const NSInteger kPollAddOptionAlertTag = 70;
const NSInteger kAiSuggestionAlertTag = 122;
const NSInteger kAiRewriteStyleSheetTag = 123;
const NSInteger kAlbumSelectionLimit = 30;
const NSInteger kAlbumBatchLimit = 10;
const NSInteger kBotMenuSheetTag = 90;
const NSInteger kBotButtonsSheetTag = 91;
const NSInteger kBotPasswordAlertTag = 97;
const NSInteger kBotStartAlertTag = 99;
const NSInteger kAllowBotAlertTag = 100;
const NSInteger kTextLinksSheetTag = 101;
const NSInteger kPeerMenuSheetTag = 103;
const NSInteger kHeldLinkSheetTag = 104;
const NSInteger kFailedMessageSheetTag = 105;
const NSInteger kPinOptionsSheetTag = 106;
const NSInteger kActionBarBlockSheetTag = 107;
const NSInteger kActionBarReportAlertTag = 108;
const NSInteger kActionBarSharePhoneAlertTag = 109;
const NSInteger kEffectPickerSheetTag = 110;
const NSInteger kFactCheckAlertTag = 111;
const NSInteger kSendAsSheetTag = 112;
const NSInteger kApprovePostAlertTag = 114;
const NSInteger kDeclinePostAlertTag = 115;
const NSInteger kSuggestPostPriceAlertTag = 117;
const NSInteger kSuggestPostTimingSheetTag = 118;
const NSInteger kChecklistEditAlertTag = 119;
const NSInteger kChecklistDeleteTaskSheetTag = 120;
const NSInteger kChecklistTaskMenuSheetTag = 124;
const NSInteger kBankCardSheetTag = 121;
const NSInteger kGroupBotCommandsPickSheetTag = 125;
const NSInteger kQuoteOutdatedAlertTag = 126;
const NSInteger kWallpaperRevertAlertTag = 127;
const NSInteger kBotRequestPhoneAlertTag = 129;
const NSInteger kBotRequestLocationAlertTag = 130;
const NSInteger kModerationConfirmSheetTag = 131;

- (Class)videoCaptureClass {
	if (![UIImagePickerController isSourceTypeAvailable:
				UIImagePickerControllerSourceTypeCamera])
		return Nil;
	return NSClassFromString(@"TGVideoCaptureViewController");
}

- (BOOL)cameraAvailable {
	return [UIImagePickerController isSourceTypeAvailable:
			UIImagePickerControllerSourceTypeCamera];
}

- (UIImage *)pasteboardImage {
	UIPasteboard *board = [UIPasteboard generalPasteboard];
	UIImage *image = board.image;
	if (image)
		return image;
	id first = [board.images firstObject];
	return [first isKindOfClass:UIImage.class] ? first : nil;
}

- (BOOL)pasteboardHoldsImage {
	return [[UIPasteboard generalPasteboard]
		containsPasteboardTypes:UIPasteboardTypeListImage];
}

- (void)attachTapped {
	if (self.composeMode == TGComposeModeEdit) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Toast_CantAttachWhileEditing()
						seconds:3
					   onCommit:nil];
		return;
	}

	NSTimeInterval startedAt = TGPerfLogging()
		? [NSDate timeIntervalSinceReferenceDate]
		: 0;
	BOOL canSendPhotos = !self.composerState || self.composerState.canSendPhotos;
	BOOL canSendVideos = !self.composerState || self.composerState.canSendVideos;
	BOOL canSendVideoNotes = !self.composerState || self.composerState.canSendVideoNotes;
	BOOL canSendAudios = !self.composerState || self.composerState.canSendAudios;

	NSMutableArray *actions = [NSMutableArray array];
	if ([self cameraAvailable] && canSendPhotos)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Common_TakePhoto() handler:^{
			[self takePhoto];
		}]];
	if (canSendPhotos || canSendVideos)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_AttachmentMenu_PhotoOrVideo() handler:^{
			[self pickMedia];
		}]];
	if ([TGAssetPicker available] && (canSendPhotos || canSendVideos))
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Attachment_PhotoAlbum() handler:^{
			[self pickPhotoAlbum];
		}]];
	if ([self videoCaptureClass]) {
		if (canSendVideos)
			[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Message_Video() handler:^{
				[self captureVideoRound:NO];
			}]];
		if (canSendVideoNotes)
			[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Message_VideoMessage() handler:^{
				[self captureVideoRound:YES];
				[self.videoNoteShooter beginLockedRecording];
			}]];
	}
	if ([self pasteboardHoldsImage] && canSendPhotos)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Attachment_Pasteboard() handler:^{
			[self pastePhoto];
		}]];
	if (canSendAudios)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Cache_Music() handler:^{
			[self pickMusic];
		}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Attachment_Location() handler:^{
		[self showLocationOptions];
	}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Attachment_Contact() handler:^{
		[self pickContact];
	}]];
	if (self.chatCanReceiveGift)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Attachment_Gift() handler:^{
			[self attachGiftTapped];
		}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Common_More() handler:^{
		[self showAttachMore];
	}]];

	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:nil target:nil];
	[sheet tg_showFromRect:CGRectMake(0, 0, 41, kInputHeight) inView:self.inputBar];
	if (startedAt > 0)
		NSLog(@"PERF attach sheet up in %.0f ms",
			([NSDate timeIntervalSinceReferenceDate] - startedAt) * 1000.0);
}

- (void)captureVideoRound:(BOOL)round {
	Class shooterClass = [self videoCaptureClass];
	if (!shooterClass)
		return;

	if (round) {
		self.sendMediaOnce = NO;
		self.pendingSelfDestructSeconds = 0;
	}

	TGVideoCaptureViewController *shooter =
		[[shooterClass alloc] initWithRoundVideoNote:round];
	if (!shooter)
		return;

	__weak typeof(self) weakSelf = self;
	shooter.onFinish = ^(NSString *path, NSTimeInterval duration, CGSize dimensions) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.videoNoteShooter = nil;
		[strongSelf sendCapturedVideoAtPath:path duration:duration
							   size:dimensions
							  round:round];
	};
	shooter.onCancel = ^{
		TGChatViewController *strongSelf = weakSelf;
		strongSelf.videoNoteShooter = nil;
	};

	if (!round) {
		[self presentViewController:shooter animated:YES completion:nil];
		return;
	}

	[self stopVideoNote];
	[self.input resignFirstResponder];
	self.videoNoteShooter = shooter;
	CGRect strip = CGRectMake(0, self.view.bounds.size.height - kInputHeight,
		self.view.bounds.size.width, kInputHeight);
	[shooter presentOverParent:self controlsFrame:strip];
}

- (void)sendCapturedVideoAtPath:(NSString *)path
					   duration:(NSTimeInterval)duration
						   size:(CGSize)dimensions
						  round:(BOOL)round {
	if (!path.length)
		return;

	if (self.postingBlocked) {
		[[NSFileManager defaultManager] removeItemAtPath:path error:nil];
		return;
	}

	if ([self blockSendForSlowMode]) {
		[[NSFileManager defaultManager] removeItemAtPath:path error:nil];
		return;
	}

	if (!round) {
		[self clearComposeState];
		[self presentSendPreviewForImage:nil videoPath:path videoDuration:duration videoSize:dimensions];
		return;
	}

	NSInteger side = (NSInteger)MIN(dimensions.width, dimensions.height);

	NSDictionary *sendOptions = [self sendOptionsDictionary];
	[TGMessageService sendChatAction:@"uploadingVideoNote" toChat:self.chatId thread:self.threadId];
	[TGMessageService sendVideoNoteAtPath:path
								   toChat:self.chatId
								   thread:self.threadId
					  directMessagesTopic:self.directMessagesTopicId
								  replyTo:self.replyToId
								 duration:(NSInteger)duration
									 side:side
								  options:sendOptions
							   completion:[self mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendMessage()]];

	[self clearComposeState];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			[TGMessageService sendChatAction:@"cancel" toChat:self.chatId thread:self.threadId];
			[self reload];
		});
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex) {
		if (sheet.tag == kPeerMenuSheetTag) {
			self.peerMenuUserId = 0;
			self.peerMenuName = nil;
		} else if (sheet.tag == kHeldLinkSheetTag) {
			self.heldLinkURL = nil;
		} else if (sheet.tag == kFailedMessageSheetTag) {
			self.failedMessageId = 0;
		} else if (sheet.tag == kPinOptionsSheetTag) {
			self.pinMessageId = 0;
		} else if (sheet.tag == kChecklistDeleteTaskSheetTag) {
			self.checklistDeleteMessageId = 0;
			self.checklistDeleteTaskId = 0;
		} else if (sheet.tag == kChecklistTaskMenuSheetTag) {
			self.checklistMenuMessageId = 0;
			self.checklistMenuTaskId = 0;
			self.checklistMenuTaskText = nil;
		} else if (sheet.tag == kBankCardSheetTag) {
			self.bankCardNumber = nil;
			self.bankCardActions = nil;
		}
		return;
	}

	NSString *chosen = [sheet buttonTitleAtIndex:index];
	if (!chosen)
		return;
	if (sheet.tag == kTextLinksSheetTag) {
		if (index >= 0 && index < (NSInteger)self.tappedLinkTargets.count)
			[self followTextTarget:[self.tappedLinkTargets objectAtIndex:index]];
		self.tappedLinkTargets = nil;
		return;
	}
	if (sheet.tag == kPeerMenuSheetTag) {
		[self runPeerMenuOption:chosen];
		return;
	}
	if (sheet.tag == kHeldLinkSheetTag) {
		[self runHeldLinkOption:chosen];
		return;
	}
	if (sheet.tag == kFailedMessageSheetTag) {
		[self runFailedMessageOption:chosen];
		return;
	}
	if (sheet.tag == kForwardSheetTag) {
		[self forwardWithCopy:(index >= 1) removeCaptions:(index == 2)];
		return;
	}
	if (sheet.tag == kPinOptionsSheetTag) {
		[self runPinOption:chosen];
		return;
	}
	if (sheet.tag == kChecklistDeleteTaskSheetTag) {
		[self performDeleteChecklistTask];
		return;
	}
	if (sheet.tag == kChecklistTaskMenuSheetTag) {
		[self runChecklistTaskMenuOption:chosen];
		return;
	}
	if (sheet.tag == kActionBarBlockSheetTag) {
		if (index != sheet.cancelButtonIndex)
			[self runActionBarBlockOption:chosen];
		return;
	}
	if (sheet.tag == kEffectPickerSheetTag) {
		if (index != sheet.cancelButtonIndex)
			[self runEffectPickerIndex:index];
		return;
	}
	if (sheet.tag == kSendAsSheetTag) {
		[self runSendAsPickerIndex:index];
		return;
	}
	if (sheet.tag == kBankCardSheetTag) {
		[self runBankCardOptionIndex:index];
		return;
	}
	if (sheet.tag == kSuggestPostTimingSheetTag) {
		if (index != sheet.cancelButtonIndex)
			[self runSuggestPostTimingOption:chosen];
		return;
	}
	if (sheet.tag == kReportSheetTag) {
		if (index < (NSInteger)self.reportOptions.count)
			[self reportMessages:self.reportMessageIds
						 optionId:((TDReportOption *)self.reportOptions[index]).identifier];
		return;
	}
	if (sheet.tag == kBotMenuSheetTag) {
		[self runBotMenu:chosen];
		return;
	}
	if (sheet.tag == kBotButtonsSheetTag) {
		[self runBotButtonAtIndex:index];
		return;
	}
	if (sheet.tag == kGroupBotCommandsPickSheetTag) {
		if (index != sheet.cancelButtonIndex)
			[self runGroupBotCommandsPick:index];
		return;
	}
	if (sheet.tag == kLocationSheetTag) {
		[self runLocationOption:chosen];
		return;
	}
	if (sheet.tag == kTextToolsSheetTag) {
		[self runTextToolAtIndex:index];
		return;
	}
	if (sheet.tag == kAiRewriteStyleSheetTag) {
		[self runAiRewriteStyleAtIndex:index];
		return;
	}
	if (sheet.tag == kPinnedSheetTag) {
		if (index != sheet.cancelButtonIndex) {
			if ([chosen isEqualToString:TGStr_Chat_PinnedListPreview_ShowAllMessages()])
				[self showAllPinnedMessages];
			else
				[self unpinEverything];
		}
		return;
	}
	if (sheet.tag == kSelectionMoreSheetTag) {
		[self runSelectionMore:chosen];
		return;
	}
	if (sheet.tag == kLinkSheetTag) {
		NSString *link = self.pendingLinkURL;
		self.pendingLinkURL = nil;
		if (!link.length)
			return;
		if (index == 0)
			[self openExternalLink:link];
		else
			[UIPasteboard generalPasteboard].string = link;
		return;
	}
	if (sheet.tag == kModerationSheetTag) {
		[self runModerationAction:chosen];
		return;
	}
	if (sheet.tag == kModerationConfirmSheetTag) {
		NSString *pending = self.pendingModerationAction;
		self.pendingModerationAction = nil;
		if (index != sheet.cancelButtonIndex && pending.length)
			[self performModerationAction:pending];
		return;
	}
	if (sheet.tag == kSelectionDeleteSheetTag) {
		if (index == sheet.cancelButtonIndex)
			return;
		[self deleteSelectedForEveryone:[chosen isEqualToString:TGStr_Stickers_Delete_ForEveryone()]];
		return;
	}
}

- (void)attachGiftTapped {
	if (!self.chatCanReceiveGift)
		return;
	TGStarsViewController *stars = [[TGStarsViewController alloc] init];
	stars.opensGiftCatalogue = YES;
	stars.giftPresetName = self.chatTitle;
	if (self.group)
		stars.giftPresetChatId = self.chatId;
	else {
		int64_t userId = self.chatId;
		int64_t secretUserId = [TGChatService secretChatUserIdForChat:self.chatId];
		if (secretUserId != 0)
			userId = secretUserId;
		stars.giftPresetUserId = userId;
	}
	[self.navigationController pushViewController:stars animated:YES];
}

- (void)showAttachMore {
	BOOL canSendDocuments = !self.composerState || self.composerState.canSendDocuments;
	BOOL canSendOtherMessages = !self.composerState || self.composerState.canSendOtherMessages;
	BOOL canSendPolls = !self.composerState || self.composerState.canSendPolls;

	BOOL canUseQuickReplies = [TGSettingsService isPremiumAccount]
		&& !self.group
		&& !self.chatIsWithBot
		&& ![self isRemindersChat]
		&& ![TGContactsService isSecretChat:self.chatId];

	NSMutableArray *actions = [NSMutableArray array];
	void (^whenPostingAllowed)(void (^)(void)) = ^(void (^action)(void)) {
		if (!self.postingBlocked)
			action();
	};
	if (canSendDocuments)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_AttachmentMenu_SendAsFiles() handler:^{
			whenPostingAllowed(^{
				self.attachMode = @"document";
				[self pickMedia];
			});
		}]];
	if (canSendOtherMessages)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Message_Animation() handler:^{
			whenPostingAllowed(^{ [self showGifPicker]; });
		}]];
	if (canSendPolls)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_AttachmentMenu_Poll() handler:^{
			whenPostingAllowed(^{ [self showPollComposer]; });
		}]];
	if (canUseQuickReplies)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Premium_Business_Replies_Title() handler:^{
			whenPostingAllowed(^{ [self showQuickReplies]; });
		}]];
	if (self.chatIsWithBot || self.groupBotCommandGroups.count)
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Attachment_Bot() handler:^{
			whenPostingAllowed(^{
				if (self.group)
					[self showGroupBotCommandsMenu];
				else
					[self showBotMenu];
			});
		}]];

	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:nil target:nil];
	[sheet tg_showFromRect:CGRectMake(0, 0, 41, kInputHeight) inView:self.inputBar];
}

@end
