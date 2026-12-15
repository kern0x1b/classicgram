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

@implementation TGChatViewController (Navigation)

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
			[strongSelf showAlertTitle:TGStr_Alert_Title_Resolve_ErrorNotFound() message:nil];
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
			[strongSelf showAlertTitle:TGStr_Alert_Title_Resolve_ErrorNotFound() message:TGFriendlyErrorText(error.message, TGStr_Resolve_ErrorNotFound())];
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
			[strongSelf showAlertTitle:TGStr_Alert_Title_Chat_ToastQuoteChatUnavailbalePrivateChat() message:TGStr_Chat_ToastQuoteChatUnavailbalePrivateChat()];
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
										   [strongSelf showAlertTitle:TGStr_Alert_Title_Conversation_CommentsNoLongerAvailable() message:nil];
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
