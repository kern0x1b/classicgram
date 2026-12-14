#import "TDLib.h"
#import "TGAppCoordinator.h"
#import "TGAppCoordinator+URLRouting.h"
#import "TGClient.h"
#import "TGClient+WebLinks.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Search.h"
#import "TGChatSummary.h"
#import "TGClient+Network.h"
#import "TGClient+Channels.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Contacts.h"
#import "TGSnackbar.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageService.h"
#import "TGContactsService.h"
#import "TGStickerCatalogService.h"
#import "TGStickersViewController.h"
#import "TGProxyViewController.h"
#import "TGProfileViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGClient+Translation.h"
#import "TGAlertView.h"
#import "TGProxyService.h"
#import "TGChatService.h"
#import "TGSettingsService.h"
#import "TGWebLinkService.h"
#import "TDError.h"
#import "TGBotAddToChat.h"
#import "TGBotService.h"
#import "TGBotStartLink.h"
#import "TGChatFolderLinkPreviewViewController.h"
#import "TGFriendlyError.h"
#import "RootViewController.h"

const NSInteger kAppLanguagePackAlertTag = 124;
const NSInteger kAppJoinLinkAlertTag = 125;
const NSInteger kAppBotStartAlertTag = 123;

@implementation TGAppCoordinator (URLRouting)

- (BOOL)handleAppURL:(NSURL *)url {
	NSString *scheme = url.scheme;
	NSString *host = url.host;
	NSLog(@"handleAppURL: %@", host ?: @"(launch)");

	if ([scheme isEqualToString:@"tg"] || [scheme isEqualToString:@"telegram"])
		return [self handleTelegramLinkURL:url host:host];

	return NO;
}

- (BOOL)handleTelegramLinkURL:(NSURL *)url host:(NSString *)host {
	if ([host isEqualToString:@"resolve"]) {
		[self resolveAndHandleTelegramLinkURL:url];
		return YES;
	}

	if ([host isEqualToString:@"join"]) {
		[self resolveAndHandleTelegramLinkURL:url];
		return YES;
	}

	if ([host isEqualToString:@"addlist"]) {
		[self handleChatFolderInviteLinkURL:url];
		return YES;
	}

	if ([host isEqualToString:@"addstickers"] || [host isEqualToString:@"addemoji"]) {
		[self resolveAndHandleStickerSetLinkURL:url];
		return YES;
	}

	if ([host isEqualToString:@"proxy"] || [host isEqualToString:@"socks"]) {
		[self resolveAndHandleProxyLinkURL:url];
		return YES;
	}

	if ([host isEqualToString:@"setlanguage"]) {
		[self resolveAndHandleLanguagePackLinkURL:url];
		return YES;
	}

	[self showLinkCouldNotBeOpenedToast];
	return YES;
}

- (void)resolveAndHandleTelegramLinkURL:(NSURL *)url {
	NSString *link = url.absoluteString;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService resolveLink:link completion:^(TDInternalLinkType *info, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (info.kind == TDInternalLinkTypeKindInternalLinkTypeBotStart || info.kind == TDInternalLinkTypeKindInternalLinkTypeBotStartInGroup) {
			[strongSelf handleBotStartLinkURL:url];
			return;
		}
		if (info.kind == TDInternalLinkTypeKindInternalLinkTypePublicChat) {
			[strongSelf openPublicChatLinkWithInfo:(TDInternalLinkTypePublicChat *)info];
			return;
		}
		if (info.kind == TDInternalLinkTypeKindInternalLinkTypeMessage) {
			[strongSelf openMessageLinkURL:link];
			return;
		}
		if (info.kind == TDInternalLinkTypeKindInternalLinkTypeChatBoost) {
			NSString *infoUrl = ((TDInternalLinkTypeChatBoost *)info).url;
			NSString *boostUrl = infoUrl.length ? infoUrl : link;
			[strongSelf openChatBoostLinkURL:boostUrl];
			return;
		}
		if (info.kind == TDInternalLinkTypeKindInternalLinkTypeChatInvite) {
			NSString *inviteLink = ((TDInternalLinkTypeChatInvite *)info).inviteLink;
			NSString *invite = inviteLink.length ? inviteLink : link;
			if (invite.length) {
				[strongSelf openChatInviteLinkURL:invite];
				return;
			}
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		if (info.kind == TDInternalLinkTypeKindInternalLinkTypeUserToken) {
			NSString *token = ((TDInternalLinkTypeUserToken *)info).token;
			if (token.length) {
				[strongSelf openUserTokenLinkURL:token];
				return;
			}
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		[strongSelf showLinkCouldNotBeOpenedToast];
	}];
}

- (void)openChatInviteLinkURL:(NSString *)link {
	__weak typeof(self) weakSelf = self;
	[TGChatService previewInviteLink:link completion:^(TDChatInviteLinkInfo *info, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!info) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		int64_t known = info.chatId;
		if (known) {
			[strongSelf openChatFromNotification:known focusMessageId:0];
			return;
		}
		[strongSelf confirmJoinChatByInviteLinkURL:link info:info];
	}];
}

- (void)confirmJoinChatByInviteLinkURL:(NSString *)link info:(TDChatInviteLinkInfo *)info {
	self.pendingInviteLink = link;
	NSString *chatTitle = info.title;
	if (!chatTitle.length)
		chatTitle = TGStr_InviteLink_InviteLink();
	BOOL requiresApproval = info.createsJoinRequest;
	NSInteger memberCount = info.memberCount;
	NSString *membersLine = memberCount > 0
		? TGStr_Conversation_StatusMembers(memberCount)
		: nil;
	NSString *action = requiresApproval
		? TGStr_Chat_RequestToJoinPrompt()
		: TGStr_Chat_JoinPrompt();
	NSString *message = membersLine.length
		? [NSString stringWithFormat:@"%@\n%@", membersLine, action]
		: action;
	NSString *confirmTitle = requiresApproval
		? TGStr_MemberRequests_RequestToJoin()
		: TGStr_Channel_JoinChannel();
	TGAlertView *ask = [TGAlertView alloc];
	ask = [ask initWithTitle:chatTitle
					 message:message
					delegate:self
		   cancelButtonTitle:TGStr_Common_Cancel()
		   otherButtonTitles:confirmTitle, nil];
	ask.tag = kAppJoinLinkAlertTag;
	[ask show];
}

- (void)handleJoinLinkAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *link = self.pendingInviteLink;
	self.pendingInviteLink = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !link.length)
		return;
	[self joinChatByInviteLinkURL:link];
}

- (void)showJoinLinkAlertTitle:(NSString *)title message:(NSString *)message {
	dispatch_async(dispatch_get_main_queue(), ^{
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:title
							 message:message
							delegate:nil
				   cancelButtonTitle:TGStr_Common_OK()
				   otherButtonTitles:nil];
		[alert show];
	});
}

- (void)joinChatByInviteLinkURL:(NSString *)link {
	__weak typeof(self) weakSelf = self;
	[TGChatService joinChatByInviteLink:link completion:^(int64_t joinedChatId, BOOL requestSent, NSString *errorCode, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (joinedChatId) {
			[strongSelf openChatFromNotification:joinedChatId focusMessageId:0];
			return;
		}
		if (requestSent) {
			[strongSelf showJoinLinkAlertTitle:@"" message:TGStr_Group_RequestToJoinSent()];
			return;
		}
		if ([errorCode isEqualToString:@"GUARD_BOT_REQUIRED"]) {
			[strongSelf showJoinLinkAlertTitle:TGStr_Login_Fee_Verification_Title()
										message:TGStr_Chat_VerificationRequiredMessage()];
			return;
		}
		if ([errorCode isEqualToString:@"GUARD_BOT_DECLINED"]) {
			[strongSelf showJoinLinkAlertTitle:TGStr_Chat_VerificationDeclined()
										message:TGStr_Chat_VerificationDeclinedMessage()];
			return;
		}
		[strongSelf showLinkCouldNotBeOpenedToast];
	}];
}

- (void)openUserTokenLinkURL:(NSString *)token {
	__weak typeof(self) weakSelf = self;
	[TGContactsService userForToken:token completion:^(TDUser *user, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int64_t userId = user.identifier;
		if (!userId) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		[TGContactsService ensureUserName:userId completion:^{
			TGAppCoordinator *nameSelf = weakSelf;
			if (!nameSelf)
				return;
			NSString *name = [TGContactsService nameForUserId:userId];
			if (!name) {
				[nameSelf showLinkCouldNotBeOpenedToast];
				return;
			}
			[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
				TGAppCoordinator *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (!chatId) {
					[innerSelf showLinkCouldNotBeOpenedToast];
					return;
				}
				[TGProfileViewController showProfileForChatId:chatId
													   userId:userId
														title:name
												 inNavigation:[innerSelf navigationControllerForPush]];
			}];
		}];
	}];
}

- (void)openChatBoostLinkURL:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService resolveBoostLink:url completion:^(NSNumber *chatId, BOOL isPublic, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !chatId) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		int64_t resolvedChatId = [chatId longLongValue];
		[TGChatService isChannelChat:resolvedChatId completion:^(BOOL isChannel, TDError *channelError) {
			TGAppCoordinator *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (channelError) {
				[innerSelf showLinkCouldNotBeOpenedToast];
				return;
			}
			TGProfileBoostsViewController *boosts = [[TGProfileBoostsViewController alloc] init];
			boosts.chatId = resolvedChatId;
			boosts.channel = isChannel;
			[[innerSelf navigationControllerForPush] pushViewController:boosts animated:YES];
		}];
	}];
}

- (void)openPublicChatLinkWithInfo:(TDInternalLinkTypePublicChat *)info {
	NSString *username = info.chatUsername;
	if (!username.length) {
		[self showLinkCouldNotBeOpenedToast];
		return;
	}
	BOOL openProfile = info.openProfile;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService publicChatWithUsername:username completion:^(TGChatSummary *chat, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		if (openProfile) {
			int64_t userId = chat.isPrivate ? chat.chatId : 0;
			[TGProfileViewController showProfileForChatId:chat.chatId
												   userId:userId
													title:chat.title
											inNavigation:[strongSelf navigationControllerForPush]];
			return;
		}
		[strongSelf openChatFromNotification:chat.chatId focusMessageId:0];
	}];
}

- (void)openMessageLinkURL:(NSString *)link {
	__weak typeof(self) weakSelf = self;
	[TGMessageService messageLinkInfoWithUrl:link completion:^(TDMessageLinkInfo *info, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !info.chatId) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		int64_t messageId = info.message ? info.message.identifier : 0;
		[strongSelf openChatFromNotification:info.chatId focusMessageId:messageId];
	}];
}

- (void)resolveAndHandleStickerSetLinkURL:(NSURL *)url {
	NSString *link = url.absoluteString;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService resolveLink:link completion:^(TDInternalLinkType *info, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *name = info.kind == TDInternalLinkTypeKindInternalLinkTypeStickerSet ? ((TDInternalLinkTypeStickerSet *)info).stickerSetName : nil;
		if (!name.length) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		[strongSelf openStickerSetLinkWithName:name];
	}];
}

- (void)openStickerSetLinkWithName:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService stickerSetWithName:name completion:^(TDStickerSet *set) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!set) {
			[strongSelf showStickerSetNotFoundToast];
			return;
		}
		TGStickersViewController *preview = [[TGStickersViewController alloc] initWithPage:TGStickersPageSet];
		preview.set = set;
		preview.setId = set.identifier;
		[[strongSelf navigationControllerForPush] pushViewController:preview animated:YES];
	}];
}

- (void)resolveAndHandleProxyLinkURL:(NSURL *)url {
	NSString *link = url.absoluteString;
	__weak typeof(self) weakSelf = self;
	[TGProxyService proxyFromLink:link completion:^(TDProxy *proxy, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !proxy) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		[TGProxyViewController presentFormForProxyLink:link inNavigationController:[strongSelf navigationControllerForPush]];
	}];
}

- (void)resolveAndHandleLanguagePackLinkURL:(NSURL *)url {
	NSString *link = url.absoluteString;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService resolveLink:link completion:^(TDInternalLinkType *info, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *packId = info.kind == TDInternalLinkTypeKindInternalLinkTypeLanguagePack ? ((TDInternalLinkTypeLanguagePack *)info).languagePackId : nil;
		if (!packId.length) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		[TGSettingsService languagePackInfoForId:packId completion:^(TDLanguagePackInfo *pack) {
			TGAppCoordinator *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (!pack) {
				[innerSelf showLinkCouldNotBeOpenedToast];
				return;
			}
			NSString *name = pack.nativeName;
			if (!name.length) {
				NSLog(@"language pack %@ has no native name", packId);
				name = TGStr_Settings_AppLanguage();
			}
			innerSelf.pendingLanguagePackId = packId;
			TGAlertView *ask = [TGAlertView alloc];
			ask = [ask initWithTitle:name
							 message:TGStr_ApplyLanguage_ChangeLanguageOfficialText(name)
							delegate:innerSelf
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_Conversation_ApplyLocalization(), nil];
			ask.tag = kAppLanguagePackAlertTag;
			[ask show];
		}];
	}];
}

- (void)handleLanguagePackAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *packId = self.pendingLanguagePackId;
	self.pendingLanguagePackId = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !packId.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService applyLanguagePack:packId completion:^(BOOL success, BOOL packNotFound) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!success) {
			NSString *message = packNotFound
				? TGStr_ApplyLanguage_LanguageNotSupportedError()
				: TGStr_Login_UnknownError();
			dispatch_async(dispatch_get_main_queue(), ^{
				[TGSnackbar showInView:strongSelf.window.rootViewController.view text:message seconds:3 onCommit:nil];
			});
			return;
		}
		dispatch_async(dispatch_get_main_queue(), ^{
			[TGSnackbar showInView:strongSelf.window.rootViewController.view text:TGStr_ApplyLanguage_ApplySuccess() seconds:3 onCommit:nil];
		});
	}];
}

- (void)showLinkCouldNotBeOpenedToast {
	dispatch_async(dispatch_get_main_queue(), ^{
		[TGSnackbar showInView:self.window.rootViewController.view
						   text:TGStr_Toast_CouldNotOpenLink()
						seconds:2
					   onCommit:nil];
	});
}

- (void)showStickerSetNotFoundToast {
	dispatch_async(dispatch_get_main_queue(), ^{
		[TGSnackbar showInView:self.window.rootViewController.view
						   text:TGStr_StickerPack_ErrorNotFound()
						seconds:2
					   onCommit:nil];
	});
}

- (void)handleBotStartLinkURL:(NSURL *)url {
	NSString *link = url.absoluteString;
	__weak typeof(self) weakSelf = self;
	[TGBotService internalLinkTypeWithLink:link completion:^(TDInternalLinkType *type, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			dispatch_async(dispatch_get_main_queue(), ^{
				[TGSnackbar showInView:strongSelf.window.rootViewController.view
								  text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
							   seconds:3
							  onCommit:nil];
			});
			return;
		}
		TGBotStartLink *startLink = [TGBotStartLink linkForType:type];
		if (!startLink) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		NSString *username = startLink.username;
		if (!username.length) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		if (startLink.kind != TGBotStartLinkKindPrivate) {
			[strongSelf addBotFromLink:link];
			return;
		}
		if (startLink.autostart) {
			[strongSelf startPendingAppBotLink:link];
			return;
		}
		strongSelf.pendingBotStartLink = link;
		NSString *askTitle = [NSString stringWithFormat:@"@%@", username];
		TGAlertView *ask = [TGAlertView alloc];
		ask = [ask initWithTitle:askTitle
						 message:TGStr_Chat_StartAChatWithThisBot()
						delegate:strongSelf
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_UserInfo_StartSecretChatStart(), nil];
		ask.tag = kAppBotStartAlertTag;
		[ask show];
	}];
}

- (void)addBotFromLink:(NSString *)link {
	__weak typeof(self) weakSelf = self;
	[TGBotAddToChat presentForLink:link
					fromController:self.window.rootViewController
						anchorRect:CGRectZero
						anchorView:nil
						completion:^(int64_t addedChatId, TDError *addError) {
							TGAppCoordinator *strongSelf = weakSelf;
							if (!strongSelf)
								return;
							if (addedChatId) {
								[strongSelf openChatFromNotification:addedChatId];
								return;
							}
							if (!addError)
								return;
							[strongSelf showBotAddFailure:addError];
						}];
}

- (void)showBotAddFailure:(TDError *)addError {
	NSString *message = [addError.message isEqualToString:@"noChats"]
		? TGStr_Bot_AddToChatNoChats()
		: TGFriendlyErrorText(addError.message, TGStr_Login_UnknownError());
	dispatch_async(dispatch_get_main_queue(), ^{
		[TGSnackbar showInView:self.window.rootViewController.view text:message seconds:3 onCommit:nil];
	});
}

- (void)startPendingAppBotLink:(NSString *)link {
	if (!link.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService openBotStartLink:link completion:^(int64_t chatId, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (chatId) {
			[strongSelf openChatFromNotification:chatId];
			return;
		}
		if ([error.message isEqualToString:@"pickChat"]) {
			[strongSelf addBotFromLink:link];
			return;
		}
		if ([error.message isEqualToString:@"unsupported"]) {
			[strongSelf showLinkCouldNotBeOpenedToast];
			return;
		}
		dispatch_async(dispatch_get_main_queue(), ^{
			NSString *message = [error.message isEqualToString:@"notFound"]
				? TGStr_Resolve_ErrorNotFound()
				: TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			[TGSnackbar showInView:strongSelf.window.rootViewController.view text:message seconds:3 onCommit:nil];
		});
	}];
}

- (void)handleChatFolderInviteLinkURL:(NSURL *)url {
	NSString *urlString = url.absoluteString;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService chatFolderInviteLinkFromDeepLink:urlString completion:^(NSString *inviteLink, TDError *error) {
		TGAppCoordinator *strongSelf = weakSelf;
		if (!strongSelf || error || !inviteLink.length)
			return;
		dispatch_async(dispatch_get_main_queue(), ^{
			UINavigationController *nc = [strongSelf navigationControllerForPush];
			if (!nc)
				return;
			[TGChatFolderLinkPreviewViewController presentForInviteLink:inviteLink
											   fromNavigationController:nc];
		});
	}];
}

- (UINavigationController *)navigationControllerForPush {
	UINavigationController *detail = [RootViewController detailNavigationController];
	if (detail)
		return detail;

	UIViewController *top = self.rootViewController;
	if ([top isKindOfClass:UITabBarController.class])
		top = [(UITabBarController *)top selectedViewController];
	if ([top isKindOfClass:UISplitViewController.class])
		top = [[(UISplitViewController *)top viewControllers] lastObject];
	if ([top isKindOfClass:UINavigationController.class])
		return (UINavigationController *)top;
	return top.navigationController;
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kAppLanguagePackAlertTag) {
		[self handleLanguagePackAlert:alertView buttonIndex:buttonIndex];
		return;
	}

	if (alertView.tag == kAppJoinLinkAlertTag) {
		[self handleJoinLinkAlert:alertView buttonIndex:buttonIndex];
		return;
	}

	if (alertView.tag != kAppBotStartAlertTag)
		return;
	NSString *link = self.pendingBotStartLink;
	self.pendingBotStartLink = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !link.length)
		return;
	[self startPendingAppBotLink:link];
}

@end
