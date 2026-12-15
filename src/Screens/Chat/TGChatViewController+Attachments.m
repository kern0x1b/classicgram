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
#import "TGPerfLogging.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"

@implementation TGChatViewController (Attachments)

#pragma mark - attachments

const NSInteger kAlbumSelectionLimit = 30;
const NSInteger kAlbumBatchLimit = 10;

- (Class)videoCaptureClass {
	if (![UIImagePickerController isSourceTypeAvailable:
				UIImagePickerControllerSourceTypeCamera])
		return Nil;
	return [TGVideoCaptureViewController class];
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

- (CGRect)attachAnchorRect {
	return CGRectMake(0, 0, 41, kInputHeight);
}

- (void)attachTapped {
	if (self.composeMode == TGComposeModeEdit) {
		[self showAlertTitle:TGStr_Alert_Title_Toast_CantAttachWhileEditing() message:TGStr_Toast_CantAttachWhileEditing()];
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
	[self anchorSheetToRect:[self attachAnchorRect] inView:self.inputBar];
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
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
							   completion:[self mediaSendCompletionWithTitle:TGStr_Toast_CouldNotSendMessage() afterSend:^(TGChatViewController *chat) {
								   [TGMessageService sendChatAction:@"cancel" toChat:chat.chatId thread:chat.threadId];
							   }]];

	[self clearComposeState];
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
	[self anchorSheetToRect:[self attachAnchorRect] inView:self.inputBar];
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

@end
