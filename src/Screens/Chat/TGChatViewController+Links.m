#import "TDError.h"
#import "TGRichTextRenderer.h"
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

@implementation TGChatViewController (Links)

#pragma mark - links

- (void)openLink:(NSString *)url anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView {
	if (!url.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService internalLinkTypeWithLink:url completion:^(TDInternalLinkType *type, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotOpenLink())];
			return;
		}
		TGBotStartLink *startLink = [TGBotStartLink linkForType:type];
		NSString *username = startLink.username;
		if (!username.length) {
			[strongSelf resolveAndOpenLink:url];
			return;
		}
		if (startLink.kind != TGBotStartLinkKindPrivate) {
			[strongSelf addBotFromLink:url anchorRect:anchorRect anchorView:anchorView];
			return;
		}
		if (startLink.autostart) {
			[strongSelf startPendingBotLink:url anchorRect:anchorRect anchorView:anchorView];
			return;
		}
		strongSelf.pendingBotStartLink = url;
		NSString *botTitle = [NSString stringWithFormat:@"@%@", username];
		__weak typeof(strongSelf) weakMe = strongSelf;
		TGAlertView *ask = [[TGAlertView alloc] initWithTitle:botTitle
													  message:TGStr_Chat_StartAChatWithThisBot()
											cancelButtonTitle:TGStr_Common_Cancel()
												okButtonTitle:TGStr_UserInfo_StartSecretChatStart()
											  completionBlock:^(bool okButtonPressed) {
												  NSString *pendingLink = weakMe.pendingBotStartLink;
												  weakMe.pendingBotStartLink = nil;
												  if (!okButtonPressed || !pendingLink.length)
													  return;
												  [weakMe startPendingBotLink:pendingLink];
											  }];
		[ask show];
	}];
}

- (void)touchedMessageBackground {
	if ([self.input isFirstResponder])
		[self.input resignFirstResponder];
	else if ([self.chatSearchBar isFirstResponder])
		[self.chatSearchBar resignFirstResponder];
	else if (self.stickerPanel)
		[self toggleStickerPanel];
}

- (void)openLinkInMessage:(TGMessagePresentation *)m {
	NSString *text = [self originalTextOf:m];
	if (!text.length) {
		[self touchedMessageBackground];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGMessageService textEntitiesWithText:text completion:^(TDTextEntities *result, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_Chat_CouldNotProcessText() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		NSMutableArray *targets = [NSMutableArray array];
		for (TDTextEntity *entity in result.entities) {
			TDTextEntityTypeKind kind = entity.type.kind;
			NSString *fragment = [strongSelf fragmentOf:text entity:entity];
			if (!fragment.length)
				continue;
			if (kind == TDTextEntityTypeKindTextEntityTypeUrl) {
				[targets addObject:@{@"label" : fragment, @"url" : fragment}];
			} else if (kind == TDTextEntityTypeKindTextEntityTypeTextUrl) {
				NSString *href = ((TDTextEntityTypeTextUrl *)entity.type).url;
				if (href.length)
					[targets addObject:@{@"label" : fragment, @"url" : href}];
			} else if (kind == TDTextEntityTypeKindTextEntityTypeMention && fragment.length > 1) {
				[targets addObject:@{@"label" : fragment,
					@"mention" : [fragment substringFromIndex:1]}];
			} else if (kind == TDTextEntityTypeKindTextEntityTypeMentionName) {
				int64_t mentioned = ((TDTextEntityTypeMentionName *)entity.type).userId;
				if (mentioned > 0)
					[targets addObject:@{@"label" : fragment,
						@"userId" : @(mentioned)}];
			} else if ((kind == TDTextEntityTypeKindTextEntityTypeHashtag ||
						   kind == TDTextEntityTypeKindTextEntityTypeCashtag) &&
				fragment.length > 1) {
				[targets addObject:@{@"label" : fragment, @"hashtag" : fragment}];
			} else if (kind == TDTextEntityTypeKindTextEntityTypeBotCommand && fragment.length > 1) {
				[targets addObject:@{@"label" : fragment, @"command" : fragment}];
			} else if (kind == TDTextEntityTypeKindTextEntityTypePhoneNumber) {
				[targets addObject:@{@"label" : fragment,
					@"url" : [@"tel:" stringByAppendingString:fragment]}];
			} else if (kind == TDTextEntityTypeKindTextEntityTypeEmailAddress) {
				[targets addObject:@{@"label" : fragment,
					@"url" : [@"mailto:" stringByAppendingString:fragment]}];
			}
		}
		if (!targets.count) {
			[strongSelf tapFellThroughOnMessage:m];
			return;
		}
		if (targets.count == 1) {
			[strongSelf followTextTarget:[targets objectAtIndex:0] anchorRect:strongSelf.sheetAnchorRect anchorView:strongSelf.view];
			return;
		}
		strongSelf.tappedLinkTargets = targets;
		__weak typeof(strongSelf) weakMe = strongSelf;
		NSMutableArray *actions = [NSMutableArray array];
		NSInteger shown = MIN((NSUInteger)8, targets.count);
		for (NSInteger i = 0; i < shown; i++) {
			NSDictionary *linkTarget = [targets objectAtIndex:i];
			[actions addObject:[TGActionSheetAction actionWithTitle:linkTarget[@"label"] handler:^{
				[weakMe followTextTarget:linkTarget];
				weakMe.tappedLinkTargets = nil;
			}]];
		}
		TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_PeerInfo_PaneLinks() actions:actions actionBlock:nil target:nil];
		[TGActionSheet presentRetainedSheet:sheet fromRect:strongSelf.sheetAnchorRect inView:strongSelf.view];
	}];
}

- (TGEmojiLabel *)richBodyLabelForCell:(UITableViewCell *)cell {
	if ([cell isKindOfClass:TGMessageRowCell.class])
		return [(TGMessageRowCell *)cell tg_richTextLabel];
	return nil;
}

- (void)forgetLayoutOfMessage:(NSNumber *)messageId {
	if (messageId) {
		[self.bodyLayouts removeObjectForKey:messageId];
		[self.bodyLayoutOrder removeObject:messageId];
	}
}

- (void)followRichLink:(NSDictionary *)link inRow:(NSInteger)row anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView {
	[self anchorSheetToRow:row];
	NSString *kind = link[TGRichLinkKindKey];
	NSString *value = link[TGRichLinkValueKey];
	if (![kind isKindOfClass:NSString.class] || ![value isKindOfClass:NSString.class])
		return;

	if ([kind isEqualToString:@"url"] || [kind isEqualToString:@"bankcard"]) {
		if ([kind isEqualToString:@"bankcard"]) {
			[self followBankCardNumber:value];
			return;
		}
		[self openLink:value anchorRect:anchorRect anchorView:anchorView];
		return;
	}
	if ([kind isEqualToString:@"phone"]) {
		[self openLink:[@"tel:" stringByAppendingString:value] anchorRect:CGRectZero anchorView:nil];
		return;
	}
	if ([kind isEqualToString:@"hashtag"]) {
		[self searchChatForTag:value];
		return;
	}
	if ([kind isEqualToString:@"mention"]) {
		[self followTextTarget:@{@"mention" : (value.length > 1
									   ? [value substringFromIndex:1]
									   : value)}
					anchorRect:anchorRect
					anchorView:anchorView];
		return;
	}
	if ([kind isEqualToString:@"user"]) {
		long long userId = [value longLongValue];
		if (userId > 0)
			[self openProfileForUserId:userId];
		return;
	}
	if ([kind isEqualToString:@"timestamp"]) {
		NSTimeInterval seconds = [value doubleValue];
		if (![self openMediaTimestamp:seconds forRow:row]) {
			TGMessagePresentation *m = [self messageAtRow:row];
			if (m.kind == TDMessageContentKindMessageVoiceNote ||
				m.kind == TDMessageContentKindMessageAudio)
				[self playAudioMessage:m fromSeconds:seconds];
		}
		return;
	}
}

- (BOOL)handleRichTapInRow:(NSInteger)row {
	UITableViewCell *raw = [self.table cellForRowAtIndexPath:
			[NSIndexPath indexPathForRow:row inSection:0]];
	if (![raw isKindOfClass:TGMessageRowCell.class])
		return NO;
	id touchTracked = raw;
	if (![touchTracked lastTouchKnown])
		return NO;
	[touchTracked setLastTouchKnown:NO];

	TGEmojiLabel *body = [self richBodyLabelForCell:raw];
	TGRichTextLayout *layout = body.richLayout;
	if (!layout || body.hidden)
		return NO;

	CGPoint point = [body convertPoint:[touchTracked lastTouchInCell]
							  fromView:raw.contentView];
	CGRect box = body.bounds;
	TGMessagePresentation *m = [self messageAtRow:row];
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;

	TGRichTextRenderer *renderer = [TGRichTextRenderer rendererWithLayout:layout];
	NSDictionary *link = [renderer linkAtPoint:point inRect:box];
	if (link) {
		CGRect tapRect = [body convertRect:CGRectMake(point.x, point.y, 1, 1) toView:self.table];
		[self followRichLink:link inRow:row anchorRect:tapRect anchorView:self.table];
		return YES;
	}

	if (layout.carriesSpoilers && messageId &&
		![self.revealedSpoilers containsObject:messageId] &&
		[renderer spoilerAtPoint:point inRect:box]) {
		[self.revealedSpoilers addObject:messageId];
		[self forgetLayoutOfMessage:messageId];
		[self reloadRow:row];
		return YES;
	}

	NSNumber *block = [renderer collapsibleBlockAtPoint:point inRect:box];
	if (block && messageId) {
		NSMutableSet *open = [(self.expandedQuotes[messageId] ?: [NSSet set]) mutableCopy];
		if ([open containsObject:block])
			[open removeObject:block];
		else
			[open addObject:block];
		self.expandedQuotes[messageId] = open;
		[self forgetLayoutOfMessage:messageId];
		[self reloadRow:row];
		return YES;
	}
	return NO;
}

- (void)reloadRow:(NSInteger)row {
	[self.table reloadRowsAtIndexPaths:
			@[ [NSIndexPath indexPathForRow:row inSection:0] ]
					  withRowAnimation:UITableViewRowAnimationNone];
}

- (void)followTextTarget:(NSDictionary *)target anchorRect:(CGRect)anchorRect anchorView:(UIView *)anchorView {
	NSString *url = target[@"url"];
	if ([url isKindOfClass:NSString.class] && url.length) {
		[self openLink:url anchorRect:anchorRect anchorView:anchorView];
		return;
	}
	NSString *hashtag = target[@"hashtag"];
	if ([hashtag isKindOfClass:NSString.class] && hashtag.length) {
		[self searchChatForTag:hashtag];
		return;
	}
	NSString *command = target[@"command"];
	if ([command isKindOfClass:NSString.class] && command.length) {
		[TGMessageService sendText:command toChat:self.chatId
							 thread:self.threadId options:nil completion:nil];
		return;
	}
	NSNumber *userId = target[@"userId"];
	if ([userId isKindOfClass:NSNumber.class] && [userId longLongValue] > 0) {
		[self openProfileForUserId:[userId longLongValue]];
		return;
	}
	NSString *mention = target[@"mention"];
	if (![mention isKindOfClass:NSString.class] || !mention.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService publicLinkForUsername:mention completion:^(NSString *link, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_UserNotFound() message:TGFriendlyErrorText(error.message, TGStr_Resolve_ErrorNotFound())];
			return;
		}
		[strongSelf openLink:link anchorRect:anchorRect anchorView:anchorView];
	}];
}

- (void)resolveAndOpenLink:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGBotService internalLinkTypeWithLink:url completion:^(TDInternalLinkType *link, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotOpenLink())];
			return;
		}
		if (link.kind == TDInternalLinkTypeKindInternalLinkTypeMessage) {
			[TGMessageService messageLinkInfoWithUrl:url completion:^(TDMessageLinkInfo *info, TDError *error) {
				TGChatViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (error) {
					[innerSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotOpenLink())];
					return;
				}
				int64_t messageId = info.message ? info.message.identifier : 0;
				if (messageId && info.chatId == innerSelf.chatId &&
					[innerSelf scrollToMessageId:messageId])
					return;
				[innerSelf confirmExternalLink:url];
			}];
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
		[TGWebLinkService chatBoostLinkInfoWithUrl:url completion:^(TDChatBoostLinkInfo *info, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_ChannelNotFound() message:TGFriendlyErrorText(error.message, TGStr_Resolve_ChannelErrorNotFound())];
				return;
			}
			int64_t resolvedChatId = info.chatId;
			if (!resolvedChatId) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_ChannelNotFound() message:nil];
				return;
			}
			[TGChatService chatWithChatId:resolvedChatId completion:^(TDChat *chat, TDError *chatError) {
				TGChatViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (chatError) {
					[innerSelf showAlertTitle:TGStr_Alert_Title_ChannelNotFound() message:TGFriendlyErrorText(chatError.message, TGStr_Resolve_ChannelErrorNotFound())];
					return;
				}
				TGProfileBoostsViewController *boosts = [[TGProfileBoostsViewController alloc] init];
				boosts.chatId = resolvedChatId;
				boosts.channel = TGChatIsChannel(chat);
				[innerSelf.navigationController pushViewController:boosts animated:YES];
			}];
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

- (void)presentOauthLoginForUrl:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService oauthLinkInfoWithUrl:url completion:^(TDOauthLinkInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !info) {
			[strongSelf showAlertTitle:TGStr_AuthConfirmation_LoginFail_Title()
							   message:TGFriendlyErrorText(error.message, TGStr_AuthConfirmation_LoginFail_TextUnknown())];
			return;
		}
		NSMutableArray *codes = [NSMutableArray array];
		for (NSString *code in info.matchCodes) {
			if (code.length)
				[codes addObject:code];
		}
		if (info.matchCodeFirst && codes.count > 0) {
			[strongSelf presentOauthMatchCodePickerForUrl:url info:info codes:codes];
			return;
		}
		[strongSelf presentOauthConfirmForUrl:url info:info matchCode:@""];
	}];
}

- (void)presentOauthMatchCodePickerForUrl:(NSString *)url
									 info:(TDOauthLinkInfo *)info
									codes:(NSArray *)codes {
	NSMutableArray *actions = [NSMutableArray array];
	for (NSString *code in codes) {
		if (![code isKindOfClass:[NSString class]] || !code.length)
			continue;
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:code action:code]];
	}
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:TGStr_Common_Cancel()
								  action:@"cancel"
									type:TGActionSheetActionTypeCancel]];
	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_AuthConfirmation_Emoji_Title()
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGChatViewController *strongSelf = weakSelf;
			  if (!strongSelf)
				  return;
			  if ([action isEqualToString:@"cancel"]) {
				  [strongSelf declineOauthRequestForUrl:url];
				  return;
			  }
			  [TGWebLinkService checkOauthRequestMatchCodeWithUrl:url matchCode:action completion:^(TDOk *result, TDError *error) {
				  TGChatViewController *innerSelf = weakSelf;
				  if (!innerSelf)
					  return;
				  if (error) {
					  [innerSelf declineOauthRequestForUrl:url];
					  [innerSelf showAlertTitle:TGStr_AuthConfirmation_LoginFail_Title() message:TGFriendlyErrorText(error.message, TGStr_AuthConfirmation_LoginFail_TextUnknown())];
					  return;
				  }
				  [innerSelf presentOauthConfirmForUrl:url info:info matchCode:action];
			  }];
		  }
			   target:self];
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)declineOauthRequestForUrl:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService declineOauthRequestWithUrl:url completion:^(TDOk *result, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[strongSelf showAlertTitle:TGStr_AuthConfirmation_LoginFail_Title()
						   message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
	}];
}

- (void)presentOauthConfirmForUrl:(NSString *)url info:(TDOauthLinkInfo *)info matchCode:(NSString *)matchCode {
	NSString *domain = info.domain.length
		? info.domain
		: url;
	NSString *appName = info.verifiedAppName;
	NSMutableString *message = [NSMutableString string];
	if ([appName isKindOfClass:[NSString class]] && appName.length) {
		[message appendString:TGStr_Conversation_OpenBotLinkLogin(domain, appName)];
	} else {
		[message appendString:TGStr_AuthConfirmation_Title(domain)];
	}
	NSString *platform = info.platform;
	NSString *location = info.location;
	if ([platform isKindOfClass:[NSString class]] && platform.length) {
		[message appendFormat:@"\n\n%@", platform];
		if ([location isKindOfClass:[NSString class]] && location.length)
			[message appendFormat:@", %@", location];
	}

	__weak typeof(self) weakSelf = self;
	BOOL allowWrite = info.requestWriteAccess;
	BOOL allowPhone = info.requestPhoneNumberAccess;
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_AuthConfirmation_LogIn()
				  message:message
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_AuthConfirmation_LogIn()
		  completionBlock:^(bool okButtonPressed) {
			  TGChatViewController *strongSelf = weakSelf;
			  if (!strongSelf)
				  return;
			  if (!okButtonPressed) {
				  [strongSelf declineOauthRequestForUrl:url];
				  return;
			  }
			  [TGWebLinkService acceptOauthRequestWithUrl:url
												matchCode:matchCode
										 allowWriteAccess:allowWrite
								   allowPhoneNumberAccess:allowPhone
									tonConnectConnectData:nil
											   completion:^(TDHttpUrl *result, TDError *error) {
												   TGChatViewController *innerSelf = weakSelf;
												   if (!innerSelf)
													   return;
												   if (error) {
													   [innerSelf showAlertTitle:TGStr_AuthConfirmation_LoginFail_Title()
																		 message:TGFriendlyErrorText(error.message, TGStr_AuthConfirmation_LoginFail_TextUnknown())];
													   return;
												   }
												   if (result.url.length)
													   [TGWebViewController openURLString:result.url fromViewController:innerSelf];
												   else
													   [innerSelf showAlertTitle:TGStr_AuthConfirmation_LoginSuccess_Title() message:TGStr_AuthConfirmation_LoginSuccess_Text(domain)];
											   }];
		  }];
	[alert show];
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

- (void)confirmExternalLink:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService externalLinkInfoWithLink:url completion:^(TDLoginUrlInfo *info, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !info) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotOpenLink())];
			return;
		}
		NSString *target = url;
		BOOL needsConfirmation = YES;
		NSString *domain = nil;
		if (info.kind == TDLoginUrlInfoKindLoginUrlInfoOpen) {
			TDLoginUrlInfoOpen *open = (TDLoginUrlInfoOpen *)info;
			target = open.url.length ? open.url : url;
			needsConfirmation = !open.skipConfirmation;
		} else if (info.kind == TDLoginUrlInfoKindLoginUrlInfoRequestConfirmation) {
			TDLoginUrlInfoRequestConfirmation *confirmation = (TDLoginUrlInfoRequestConfirmation *)info;
			target = confirmation.url.length ? confirmation.url : url;
			domain = confirmation.domain;
		}
		if (!needsConfirmation) {
			[strongSelf openExternalLink:target];
			return;
		}
		if (!domain.length)
			domain = [[NSURL URLWithString:url] host] ?: url;

		strongSelf.pendingLinkURL = target;
		__weak typeof(strongSelf) weakMe = strongSelf;
		NSArray *actions = @[
			[TGActionSheetAction actionWithTitle:TGStr_Web_OpenExternal() handler:^{
				NSString *link = weakMe.pendingLinkURL;
				weakMe.pendingLinkURL = nil;
				if (!link.length)
					return;
				[weakMe openExternalLink:link];
			}],
			[TGActionSheetAction actionWithTitle:TGStr_GroupInfo_InviteLink_CopyLink() handler:^{
				NSString *link = weakMe.pendingLinkURL;
				weakMe.pendingLinkURL = nil;
				if (!link.length)
					return;
				[UIPasteboard generalPasteboard].string = link;
			}]
		];
		TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:domain actions:actions actionBlock:nil target:nil];
		[TGActionSheet presentRetainedSheet:sheet fromRect:strongSelf.sheetAnchorRect inView:strongSelf.view];
	}];
}

- (void)openExternalLink:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService externalLinkWithLink:url allowWriteAccess:NO
							   completion:^(TDHttpUrl *opened, TDError *error) {
								   TGChatViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (error || !opened.url.length) {
									   [strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotOpenLink())];
									   return;
								   }
								   [TGWebViewController openURLString:opened.url fromViewController:strongSelf];
							   }];
}

- (void)openInstantView:(NSString *)url {
	[self openInstantView:url fallbackURL:nil];
}

- (void)openInstantView:(NSString *)url fallbackURL:(NSString *)fallbackURL {
	if (!url.length)
		return;
	TGInstantViewController *reader = [[TGInstantViewController alloc] init];
	reader.url = url;
	reader.fallbackUrl = fallbackURL;
	[self.navigationController pushViewController:reader animated:YES];
}

- (void)pushRichMessageReaderWithBlocks:(NSArray *)blocks title:(NSString *)title {
	TGInstantViewController *reader = [[TGInstantViewController alloc] init];
	reader.presetBlocks = blocks;
	reader.readerTitle = title.length ? title : TGStr_Attachment_Article();
	[self.navigationController pushViewController:reader animated:YES];
}

- (void)openRichMessage:(TGMessagePresentation *)m {
	NSArray *blocks = m.richMessageBlocks;
	NSString *title = m.richTitle;

	if (m.richMessageIsFull || ![m.messageId isKindOfClass:NSNumber.class]) {
		[self pushRichMessageReaderWithBlocks:blocks title:title];
		return;
	}

	int64_t messageId = m.message.identifier;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService fullRichMessageWithChatId:self.chatId messageId:messageId
									  completion:^(TDRichMessage *full, TDError *error) {
										  TGChatViewController *strongSelf = weakSelf;
										  if (!strongSelf)
											  return;
										  if (error) {
											  [strongSelf showAlertTitle:TGStr_Alert_Title_Chat_CouldNotOpenArticle() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
											  return;
										  }
										  [strongSelf pushRichMessageReaderWithBlocks:(full.blocks.count ? full.blocks : blocks) title:title];
									  }];
}

- (NSTimeInterval)mediaTimestampInMessage:(TGMessagePresentation *)m {
	NSString *text = [self textOf:m];
	if (!text.length)
		return -1;

	NSScanner *scanner = [NSScanner scannerWithString:text];
	NSCharacterSet *digits = [NSCharacterSet decimalDigitCharacterSet];
	while (![scanner isAtEnd]) {
		[scanner scanUpToCharactersFromSet:digits intoString:NULL];
		NSInteger first = 0;
		NSInteger mark = scanner.scanLocation;
		if (![scanner scanInteger:&first])
			break;
		if (scanner.scanLocation >= text.length ||
			[text characterAtIndex:scanner.scanLocation] != ':') {
			if (scanner.scanLocation == mark)
				scanner.scanLocation = mark + 1;
			continue;
		}
		scanner.scanLocation += 1;
		NSInteger second = 0;
		if (![scanner scanInteger:&second])
			continue;
		if (scanner.scanLocation < text.length &&
			[text characterAtIndex:scanner.scanLocation] == ':') {
			scanner.scanLocation += 1;
			NSInteger third = 0;
			if ([scanner scanInteger:&third])
				return first * 3600 + second * 60 + third;
			continue;
		}
		return first * 60 + second;
	}
	return -1;
}

- (BOOL)openMediaTimestamp:(NSTimeInterval)seconds forRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	TGMessagePresentation *target = nil;

	NSNumber *replyTo = m.replyId;
	int64_t replyChatId = m.replyChatId;
	if (replyTo && (!replyChatId || replyChatId == self.chatId)) {
		for (TGMessagePresentation *candidate in self.messages)
			if ([candidate.messageId isEqual:replyTo])
				target = candidate;
	}
	if (!target)
		return NO;

	if (target.kind != TDMessageContentKindMessageVoiceNote && target.kind != TDMessageContentKindMessageAudio)
		return NO;

	[self playAudioMessage:target fromSeconds:seconds];
	return YES;
}

@end
