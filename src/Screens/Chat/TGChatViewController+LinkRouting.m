#import "TDError.h"
#import "TGMessageModel.h"
#import "TDLib.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Messages.h"
#import "TGFriendlyError.h"
#import "TGMessageService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGEmoji.h"
#import "TGInstantViewController.h"
#import "TGMessageInfoViewController.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGLinkPreviewView.h"
#import "TGClient+Bots.h"
#import "TGBotService.h"
#import "TGWebLinkService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGInviteLinkService.h"
#import "TGSettingsService.h"
#import "TGAccountInfoService.h"
#import "TGChatDerivation.h"
#import "TGBotStartLink.h"
#import "TGClient+MessageContent.h"
#import "TGClient+WebLinks.h"
#import "TGWebLinkDerivation.h"
#import "TGChatSummary.h"
#import "TGClient+Search.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Translation.h"
#import "TGStickerCatalogService.h"
#import "TGStickersViewController.h"
#import "TGRichText.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGPremiumViewController.h"
#import "TGClient+Channels.h"
#import "TGProfileBoostsViewController.h"
#import "TGStarsViewController.h"
#import "TGAlertView.h"
#import "TGWebViewController.h"
#import "TGTheme.h"
#import "TGMessageRowCell.h"
#import "TGClient+Account.h"
#import "TGSessionsViewController.h"
#import "TGPrivacyViewController.h"
#import "TGFolderListViewController.h"
#import "TGEditProfileViewController.h"
#import "TGAppLanguageViewController.h"
#import "TGAppearanceViewController.h"
#import "TGDataViewController.h"
#import "TGNotificationSettingsViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGQRCodeViewController.h"
#import "TGProfileService.h"

@implementation TGChatViewController (LinkRouting)
- (void)resolveAndOpenLink:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService resolveInternalLinkWithUrl:url completion:^(TDInternalLinkType *link, TDMessageLinkInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotOpenLink())];
			return;
		}
		if (link.kind == TDInternalLinkTypeKindInternalLinkTypeMessage) {
			int64_t messageId = info.message ? info.message.identifier : 0;
			if (messageId && info.chatId == strongSelf.chatId &&
				[strongSelf scrollToMessageId:messageId])
				return;
			[strongSelf confirmExternalLink:url];
			return;
		}
		if ([strongSelf routeInternalLink:link originalUrl:url])
			return;
		if (link && !TGWebLinkTypeSupported(link)) {
			[strongSelf explainUnsupportedLink:url];
			return;
		}
		[strongSelf confirmExternalLink:url];
	}];
}

- (BOOL)routeInternalLink:(TDInternalLinkType *)link originalUrl:(NSString *)originalUrl {
	if (!link)
		return NO;

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypePublicChat) {
		NSString *username = ((TDInternalLinkTypePublicChat *)link).chatUsername;
		if (!username.length)
			return NO;
		__weak typeof(self) weakSelf = self;
		[TGSettingsService publicChatWithUsername:username completion:^(TGChatSummary *chat, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_ChannelNotFound() message:nil];
				return;
			}
			[strongSelf openChatId:chat.chatId title:chat.title isGroup:chat.isGroup];
		}];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeUserToken) {
		NSString *token = ((TDInternalLinkTypeUserToken *)link).token;
		if (!token.length)
			return NO;
		__weak typeof(self) weakSelf = self;
		[TGContactsService userForToken:token completion:^(TDUser *user, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error || !user.identifier) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_UserNotFound() message:TGFriendlyErrorText(error.message, TGStr_Resolve_ErrorNotFound())];
				return;
			}
			[strongSelf openProfileForUserId:user.identifier];
		}];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeChatInvite) {
		NSString *invite = ((TDInternalLinkTypeChatInvite *)link).inviteLink;
		if (!invite.length)
			invite = originalUrl;
		if (!invite.length)
			return NO;
		__weak typeof(self) weakSelf = self;
		[TGInviteLinkService checkChatInviteLinkWithInviteLink:invite completion:^(TDChatInviteLinkInfo *info, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error || !info) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_InviteLinkExpired() message:TGFriendlyErrorText(error.message, TGStr_InviteLinks_InviteLinkExpired())];
				return;
			}
			int64_t known = info.chatId;
			if (known) {
				[strongSelf openChatId:known
								 title:info.title
							   isGroup:YES];
				return;
			}
			[strongSelf confirmJoinChatByInviteLink:invite info:info];
		}];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeLanguagePack) {
		NSString *packId = ((TDInternalLinkTypeLanguagePack *)link).languagePackId;
		if (!packId.length)
			return NO;
		__weak typeof(self) weakSelf = self;
		[TGSettingsService languagePackInfoWithLanguagePackId:packId completion:^(TDLanguagePackInfo *pack, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_LanguageNotSupported() message:TGFriendlyErrorText(error.message, TGStr_ApplyLanguage_LanguageNotSupportedError())];
				return;
			}
			NSString *name = pack.nativeName;
			if (!pack.identifier.length || !name.length) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_LanguageNotSupported() message:nil];
				return;
			}
			strongSelf.pendingLanguagePackId = packId;
			__weak typeof(strongSelf) weakMe = strongSelf;
			TGAlertView *ask = [[TGAlertView alloc] initWithTitle:name
														  message:TGStr_ApplyLanguage_ChangeLanguageOfficialText(name)
												cancelButtonTitle:TGStr_Common_Cancel()
													okButtonTitle:TGStr_Conversation_ApplyLocalization()
												  completionBlock:^(bool okButtonPressed) {
													  NSString *pendingPackId = weakMe.pendingLanguagePackId;
													  weakMe.pendingLanguagePackId = nil;
													  if (!okButtonPressed || !pendingPackId.length)
														  return;
													  [TGSettingsService applyLanguagePack:pendingPackId completion:^(BOOL success, BOOL packNotFound) {
														  TGChatViewController *strongApply = weakMe;
														  if (!strongApply)
															  return;
														  if (!success) {
															  if (packNotFound) {
																  [strongApply showAlertTitle:TGStr_Alert_Title_LanguageNotSupported() message:nil];
															  } else {
																  [strongApply showAlertTitle:TGStr_Alert_Title_SomethingWentWrong() message:TGStr_Login_UnknownError()];
															  }
															  return;
														  }
														  [TGSnackbar showInView:strongApply.view text:TGStr_ApplyLanguage_ApplySuccess() seconds:3 onCommit:nil];
													  }];
												  }];
			[ask show];
		}];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeChatAffiliateProgram) {
		NSString *username = ((TDInternalLinkTypeChatAffiliateProgram *)link).username;
		if (!username.length)
			return NO;
		__weak typeof(self) weakSelf = self;
		NSString *referrer = ((TDInternalLinkTypeChatAffiliateProgram *)link).referrer;
		[TGProfileService chatAffiliateProgramWithUsername:username referrer:referrer completion:^(TGChatSummary *chat, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_ChannelNotFound() message:nil];
				return;
			}
			[strongSelf openChatId:chat.chatId title:chat.title isGroup:chat.isGroup];
		}];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeStickerSet) {
		NSString *name = ((TDInternalLinkTypeStickerSet *)link).stickerSetName;
		if (!name.length)
			return NO;
		__weak typeof(self) weakSelf = self;
		[TGStickerCatalogService stickerSetWithName:name completion:^(TDStickerSet *set) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!set) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_StickerSetNotFound() message:nil];
				return;
			}
			TGStickersViewController *preview = [[TGStickersViewController alloc] initWithPage:TGStickersPageSet];
			preview.set = set;
			preview.setId = set.identifier;
			[strongSelf.navigationController pushViewController:preview animated:YES];
		}];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeOauth) {
		NSString *url = ((TDInternalLinkTypeOauth *)link).url;
		if (!url.length)
			return NO;
		[self presentOauthLoginForUrl:url];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypePremiumGiftCode) {
		NSString *code = ((TDInternalLinkTypePremiumGiftCode *)link).code;
		if (!code.length)
			return NO;
		TGPremiumViewController *premium = [[TGPremiumViewController alloc] init];
		[self.navigationController pushViewController:premium animated:YES];
		[premium checkCode:code];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeChatBoost) {
		NSString *url = ((TDInternalLinkTypeChatBoost *)link).url;
		if (!url.length)
			url = originalUrl;
		if (!url.length)
			return NO;
		__weak typeof(self) weakSelf = self;
		[TGWebLinkService chatForChatBoostLinkWithUrl:url completion:^(int64_t resolvedChatId, TDChat *chat, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_ChannelNotFound() message:TGFriendlyErrorText(error.message, TGStr_Resolve_ChannelErrorNotFound())];
				return;
			}
			if (!resolvedChatId) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_ChannelNotFound() message:nil];
				return;
			}
			TGProfileBoostsViewController *boosts = [[TGProfileBoostsViewController alloc] init];
			boosts.chatId = resolvedChatId;
			boosts.channel = TGChatIsChannel(chat);
			[strongSelf.navigationController pushViewController:boosts animated:YES];
		}];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeInstantView) {
		NSString *articleUrl = ((TDInternalLinkTypeInstantView *)link).url;
		if (!articleUrl.length)
			return NO;
		[self openInstantView:articleUrl fallbackURL:((TDInternalLinkTypeInstantView *)link).fallbackUrl];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeInvoice) {
		NSString *name = ((TDInternalLinkTypeInvoice *)link).invoiceName;
		if (!name.length)
			return NO;
		[TGStarsViewController presentInvoiceNamed:name fromViewController:self];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeUpgradedGift) {
		NSString *name = ((TDInternalLinkTypeUpgradedGift *)link).name;
		if (!name.length)
			return NO;
		TGUpgradedGiftInfoViewController *info = [[TGUpgradedGiftInfoViewController alloc]
			initWithGiftName:name
					   title:nil];
		[self.navigationController pushViewController:info animated:YES];
		return YES;
	}

	if (link.kind == TDInternalLinkTypeKindInternalLinkTypeSettings)
		return [self routeSettingsLink:((TDInternalLinkTypeSettings *)link).section];

	return NO;
}

- (BOOL)routeSettingsLink:(TDSettingsSection *)section {
	if (!section)
		return NO;

	if (section.kind == TDSettingsSectionKindSettingsSectionDevices) {
		[self.navigationController pushViewController:[[TGSessionsViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionPrivacyAndSecurity) {
		[self.navigationController pushViewController:[[TGPrivacyViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionChatFolders) {
		TGFolderListViewController *folders = [[TGFolderListViewController alloc] init];
		[self.navigationController pushViewController:folders animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionEditProfile) {
		[self.navigationController pushViewController:[[TGEditProfileViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionPremium) {
		[self.navigationController pushViewController:[[TGPremiumViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionMyStars) {
		[self.navigationController pushViewController:[[TGStarsViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionSendGift) {
		TGStarsViewController *gifts = [[TGStarsViewController alloc] init];
		gifts.opensGiftCatalogue = YES;
		[self.navigationController pushViewController:gifts animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionDataAndStorage) {
		[self.navigationController pushViewController:[[TGDataViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionAppearance) {
		[self.navigationController pushViewController:[[TGAppearanceViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionNotifications) {
		[self.navigationController pushViewController:[[TGNotificationSettingsViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionLanguage) {
		TGAppLanguageViewController *settings = [[TGAppLanguageViewController alloc] init];
		[self.navigationController pushViewController:settings animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionInAppBrowser) {
		[self.navigationController pushViewController:[[TGWebBrowserSettingsViewController alloc] init] animated:YES];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionFaq || section.kind == TDSettingsSectionKindSettingsSectionPrivacyPolicy) {
		NSString *url = section.kind == TDSettingsSectionKindSettingsSectionFaq
			? @"https://telegram.org/faq"
			: @"https://telegram.org/privacy";
		UIViewController *browser = [TGWebViewController controllerForURLString:url];
		if (browser)
			[self.navigationController pushViewController:browser animated:YES];
		else
			[TGWebViewController openURLString:url fromViewController:self];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionAskQuestion) {
		__weak typeof(self) weakSelf = self;
		[TGChatService supportChatWithCompletion:^(int64_t chatId, NSString *title, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_SupportChatUnavailable() message:TGFriendlyErrorText(error.message, TGStr_Settings_TheSupportChatCouldNotBe())];
				return;
			}
			[strongSelf openChatId:chatId title:title isGroup:NO];
		}];
		return YES;
	}

	if (section.kind == TDSettingsSectionKindSettingsSectionQrCode) {
		__weak typeof(self) weakSelf = self;
		[TGAccountInfoService publicLinkWithCompletion:^(NSString *url, NSInteger expiresIn, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error || !url.length) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_Chat_CouldNotShowQrCode() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			TGQRCodeViewController *code = [[TGQRCodeViewController alloc]
				initWithLink:url
					 caption:nil];
			[strongSelf.navigationController pushViewController:code animated:YES];
		}];
		return YES;
	}

	return NO;
}

- (void)explainUnsupportedLink:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService deepLinkInfoWithLink:url completion:^(TDDeepLinkInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotOpenLink())];
			return;
		}
		NSString *text = TGWebLinkDeepLinkText(info);
		if (!text.length) {
			[strongSelf openExternalLink:url];
			return;
		}
		[strongSelf showAlertTitle:text message:nil];
	}];
}

- (void)openChatId:(int64_t)targetChatId title:(NSString *)title isGroup:(BOOL)isGroup {
	[self openChatId:targetChatId title:title isGroup:isGroup focusMessage:0];
}

- (void)openChatId:(int64_t)targetChatId
			 title:(NSString *)title
		   isGroup:(BOOL)isGroup
	  focusMessage:(int64_t)messageId {
	[self openChatId:targetChatId title:title isGroup:isGroup focusMessage:messageId completion:nil];
}

- (void)openChatId:(int64_t)targetChatId
			 title:(NSString *)title
		   isGroup:(BOOL)isGroup
	  focusMessage:(int64_t)messageId
		completion:(void (^)(TGChatViewController *chat))completion {
	if (targetChatId == self.chatId) {
		if (messageId && ![self scrollToMessageId:messageId])
			[self loadDeeperHistoryAndScrollTo:messageId];
		if (completion)
			completion(self);
		return;
	}
	for (UIViewController *existing in self.navigationController.viewControllers) {
		if (![existing isKindOfClass:TGChatViewController.class])
			continue;
		TGChatViewController *open = (TGChatViewController *)existing;
		if (open.chatId != targetChatId)
			continue;
		open.focusMessageId = messageId;
		[self.navigationController popToViewController:existing animated:YES];
		if (messageId && ![open scrollToMessageId:messageId])
			[open loadDeeperHistoryAndScrollTo:messageId];
		if (completion)
			completion(open);
		return;
	}
	TGChatViewController *controller = [[TGChatViewController alloc] init];
	controller.chatId = targetChatId;
	controller.chatTitle = title.length ? title : @"Chat";
	controller.group = isGroup;
	controller.focusMessageId = messageId;
	[self.navigationController pushViewController:controller animated:YES];
	if (completion)
		completion(controller);
}
@end
