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
#import "TGActionSheetIndexBuilder.h"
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

													 TGActionSheet *sheetAlloc = [TGActionSheet alloc];
													 UIActionSheet *sheet =
														 [sheetAlloc initWithTitle:name
																	   delegate:innerSelf
															  cancelButtonTitle:nil
														 destructiveButtonTitle:nil
															  otherButtonTitles:nil];
													 for (NSString *title in titles)
														 [sheet addButtonWithTitle:title];
													 sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Done()];
													 sheet.tag = kModerationSheetTag;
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
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:self.moderationName
					  delegate:self
				   otherTitles:@[ action ]
			  destructiveIndex:0
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kModerationConfirmSheetTag;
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
