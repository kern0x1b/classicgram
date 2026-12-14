#import "TDLib.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGAssetPicker.h"
#import "TGChatService.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient+AiWriting.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+Groups.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGClient+Notifications.h"
#import "TGClient+Premium.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Translation.h"
#import "TGClient.h"
#import "TGContactsService.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGForwardChunking.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGImageStaging.h"
#import "TGLazyFramework.h"
#import "TGLiveLocationExpiry.h"
#import "TGLiveLocationFix.h"
#import "TGLocalization.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGMessageActionsSheet.h"
#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"
#import "TGNetworkDerivation.h"
#import "TGPopupMenu.h"
#import "TGProfileService.h"
#import "TGQuotePickerViewController.h"
#import "TGReactionPickerView.h"
#import "TGRichText.h"
#import "TGSeenByViewController.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStickerCatalogService.h"
#import "TGStrings.h"
#import "TGTextSelectionOverlay.h"
#import "TGTheme.h"
#import "TGTranslationLanguageCode.h"
#import "TGTranslationResponseStaleness.h"
#import <AssetsLibrary/AssetsLibrary.h>
#import <MediaPlayer/MediaPlayer.h>
#import <MobileCoreServices/MobileCoreServices.h>
#import <float.h>

@implementation TGChatViewController (Moderation)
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
@end
