#import "TDError.h"
#import "TGEmojiLabel.h"
#import "TGRichTextRenderer.h"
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
												  [weakMe startPendingBotLink:pendingLink anchorRect:anchorRect anchorView:anchorView];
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
				[weakMe followTextTarget:linkTarget anchorRect:weakMe.sheetAnchorRect anchorView:weakMe.view];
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

- (void)confirmExternalLink:(NSString *)url {
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService openExternalLinkWithUrl:url confirmation:^(NSString *target, NSString *domain) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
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
	} completion:^(TDHttpUrl *opened, TDError *error) {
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

@end
