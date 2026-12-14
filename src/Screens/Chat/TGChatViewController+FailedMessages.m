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

@implementation TGChatViewController (FailedMessages)

- (void)offerResendOfMessage:(int64_t)messageId {
	self.failedMessageId = messageId;
	NSInteger row = [self rowForMessageId:messageId];
	TGMessagePresentation *found = (row != NSNotFound) ? [self messageAtRow:row] : nil;
	NSString *title = TGFailedMessageTitle(found.sendErrorMessage);
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Conversation_MessageDialogRetry() handler:^{
		[weakSelf runFailedMessageOption:TGStr_Conversation_MessageDialogRetry()];
	}]];
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Common_Delete() handler:^{
		[weakSelf runFailedMessageOption:TGStr_Common_Delete()];
	}]];
	TGActionSheetAction *cancel = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancel.handler = ^{
		weakSelf.failedMessageId = 0;
	};
	[actions addObject:cancel];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:nil target:nil];
	CGRect anchorRect = (row != NSNotFound)
		? [self.table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]]
		: self.table.bounds;
	[TGActionSheet presentRetainedSheet:sheet fromRect:anchorRect inView:self.table];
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

@end
