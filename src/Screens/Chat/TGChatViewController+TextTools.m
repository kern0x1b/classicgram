#import "TGChatViewController.h"
#import "TGLinkPreviewFactory.h"
#import "TDLib.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+AiWriting.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTextService.h"
#import "TGMessagesDerivation.h"
#import "TGFriendlyError.h"
#import "TGWebLinkService.h"
#import "TGLinkPreviewPresentation.h"
#import "TGClient+WebLinks.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Translation.h"
#import "TGClient+SecretChats.h"
#import "TGTranslationLanguageCode.h"
#import "TGSnackbar.h"
#import "TGAlertView.h"
#import "TGQuickReplyListViewController.h"
#import "TGActionSheet.h"
#import "TGContactsService.h"
#import "TGMessageService.h"

@implementation TGChatViewController (TextTools)

#pragma mark - text tools

- (void)showTextTools {
	NSString *markdownToggle = TGStr_Chat_SendAsMarkdown();
	if (self.markdownComposing)
		markdownToggle = TGStr_Chat_SendAsPlainText();
	NSArray *titles = @[ markdownToggle,
						 TGStr_Chat_PreviewFormatting(),
						 TGStr_Chat_PreviewLink(),
						 TGStr_TextProcessing_TabTranslate(),
						 TGStr_TextProcessing_TabFix(),
						 TGStr_TextProcessing_TabStylize(),
						 TGStr_Chat_SaveAsQuickReply() ];
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
		NSInteger index = i;
		[actions addObject:[TGActionSheetAction actionWithTitle:[titles objectAtIndex:i] handler:^{
			[weakSelf runTextToolAtIndex:index];
		}]];
	}
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Paint_Text() actions:actions actionBlock:nil target:nil];
	[TGActionSheet presentRetainedSheet:sheet fromRect:self.sheetAnchorRect inView:self.view];
}

- (void)showAiRewriteStylePicker {
	NSString *text = [self composerText];
	if (!text.length)
		return;
	NSArray *styles = [TGTextService cachedTextCompositionStyles];
	if (!styles.count) {
		[self showAlertTitle:TGStr_Alert_Title_Chat_NoAiRewriteStyles() message:TGStr_Chat_NoAiRewriteStyles()];
		return;
	}

	NSMutableArray *names = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	for (NSDictionary *style in styles) {
		NSString *name = style[@"name"];
		if (!name.length)
			continue;
		[names addObject:name];
		NSString *title = style[@"title"];
		NSInteger index = (NSInteger)actions.count;
		[actions addObject:[TGActionSheetAction actionWithTitle:(title.length ? title : name) handler:^{
			[weakSelf runAiRewriteStyleAtIndex:index];
		}]];
	}
	self.pendingAiRewriteStyleNames = names;
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_TextProcessing_TabStylize() actions:actions actionBlock:nil target:nil];
	[TGActionSheet presentRetainedSheet:sheet fromRect:self.sheetAnchorRect inView:self.view];
}

- (void)runAiRewriteStyleAtIndex:(NSInteger)index {
	NSArray *names = self.pendingAiRewriteStyleNames;
	self.pendingAiRewriteStyleNames = nil;

	if (index < 0 || index >= (NSInteger)names.count)
		return;
	NSString *styleName = names[index];
	if (!styleName.length)
		return;

	NSString *text = [self composerText];
	if (!text.length)
		return;

	__weak typeof(self) weakSelf = self;
	[TGTextService composeTextWithAiWithText:TGMessagesFormattedText(text, @[])
					 translateToLanguageCode:@""
								   styleName:styleName
								   addEmojis:NO
								  completion:^(TDFormattedText *result, TDError *error) {
									  TGChatViewController *strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  if (!result.text.length) {
										  if ([strongSelf aiPremiumRequiredFor:error.message])
											  [strongSelf showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
														 message:TGStr_TextProcessing_LimitToast_Text()];
										  else
											  [strongSelf showAlertTitle:TGStr_Alert_Title_Toast_CouldNotRewriteText() message:nil];
										  return;
									  }
									  [strongSelf presentAiSuggestion:result.text original:text title:TGStr_TextProcessing_TitleEdit()];
								  }];
}

- (NSString *)composerText {
	return [self.input.text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)runTextToolAtIndex:(NSInteger)index {
	if (index == 0) {
		self.markdownComposing = !self.markdownComposing;
		[TGSnackbar showInView:self.view
						  text:(self.markdownComposing
									   ? TGStr_Chat_BoldItalicAndCodeWillBe()
									   : TGStr_Chat_TextWillBeSentExactly())
			seconds:3
					  onCommit:nil];
		return;
	}

	NSString *text = [self composerText];
	if (!text.length)
		return;

	__weak typeof(self) weakSelf = self;
	if (index == 1) {
		[TGMessageService parseMarkdown:text completion:^(NSString *plainText, NSArray *entities) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf showFormattingPreview:(plainText ?: text) markup:entities];
		}];
		return;
	}

	if (index == 2) {
		TDLinkPreviewOptions *options = [TGLinkPreviewFactory linkPreviewOptionsDisabled:NO url:@"" forceSmallMedia:NO forceLargeMedia:YES showAboveText:NO];
		TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
		[TGWebLinkService linkPreviewWithText:formatted linkPreviewOptions:options
								   completion:^(TDLinkPreview *result, TDError *error) {
									   TGChatViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   if (error != nil) {
									       [strongSelf showAlertTitle:TGStr_Alert_Title_Chat_CouldNotLoadPreview() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
									       return;
									   }
									   TGLinkPreviewPresentation *preview = [TGLinkPreviewPresentation presentationWithLinkPreview:result];
									   if (!preview.url.length)
										   return;
									   NSMutableArray *lines = [NSMutableArray array];
									   if (preview.siteName.length)
									   	[lines addObject:preview.siteName];
									   if (preview.title.length)
									   	[lines addObject:preview.title];
									   if (preview.bodyText.length)
									   	[lines addObject:preview.bodyText];
									   if (preview.displayUrl.length)
									   	[lines addObject:preview.displayUrl];
									   if (preview.hasInstantView)
										   [lines addObject:TGStr_Chat_InstantViewAvailable()];
									   NSString *previewTitle = preview.url;
									   NSString *previewMessage = lines.count
										   ? [lines componentsJoinedByString:@"\n"]
										   : TGStr_Chat_NothingIsKnownAboutThisLink();
									   [strongSelf showAlertTitle:previewTitle message:previewMessage];
								   }];
		return;
	}

	if (index == 3) {
		if ([TGContactsService isSecretChat:self.chatId]) {
			[self showAlertTitle:TGStr_Alert_Title_Chat_TranslateUnavailableSecretChat() message:TGStr_Chat_TranslateUnavailableSecretChat()];
			return;
		}
		NSString *preferred = [[NSLocale preferredLanguages] firstObject];
		NSString *language = TGTranslationLanguageCodeForLocaleIdentifier(preferred);
		if (!language.length) {
			[self showAlertTitle:TGStr_Alert_Title_Toast_CouldNotTranslateMessage() message:TGStr_Login_UnknownError()];
			return;
		}
		void (^performTranslate)(NSString *, NSArray *) = ^(NSString *sourceText, NSArray *sourceEntities) {
			[TGMessageService translateText:sourceText entities:sourceEntities toLanguage:language tone:nil
								  completion:^(NSString *translated, NSArray *translatedEntities, NSString *errorMessage) {
									  TGChatViewController *strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  if (!translated.length) {
										  if ([strongSelf aiPremiumRequiredFor:errorMessage])
											  [strongSelf showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
														 message:TGStr_TextProcessing_LimitToast_Text()];
										  return;
									  }
									  [strongSelf presentAiSuggestion:translated original:text title:TGStr_TextProcessing_TitleTranslate()];
								  }];
		};
		if (self.markdownComposing) {
			[TGMessageService formattedTextFromMarkdown:text
											   completion:^(NSString *parsedText, NSArray *parsedEntities) {
												   performTranslate(parsedText.length ? parsedText : text, parsedEntities);
											   }];
		} else {
			performTranslate(text, nil);
		}
		return;
	}

	if (index == 4) {
		[TGTextService fixTextWithAiWithText:TGMessagesFormattedText(text, @[]) completion:^(TDFixedText *result, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			NSString *fixed = result.text.text;
			if (!fixed.length) {
				if ([strongSelf aiPremiumRequiredFor:error.message])
					[strongSelf showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
							   message:TGStr_TextProcessing_LimitToast_Text()];
				else
					[strongSelf showAlertTitle:TGStr_Alert_Title_Toast_CouldNotFixText() message:nil];
				return;
			}
			[strongSelf presentAiSuggestion:fixed original:text title:TGStr_TextProcessing_TitleEdit()];
		}];
		return;
	}

	if (index == 5) {
		[self showAiRewriteStylePicker];
		return;
	}

	if (index == 6) {
		TGQuickReplyListViewController *list =
			[[TGQuickReplyListViewController alloc] initWithChatId:self.chatId];
		[list beginCreatingShortcutWithText:text];
		[self.navigationController pushViewController:list animated:YES];
	}
}

- (void)showFormattingPreview:(NSString *)plainText markup:(NSArray<TDTextEntity *> *)markup {
	__weak typeof(self) weakSelf = self;
	[TGTextService textEntitiesWithText:plainText completion:^(TDTextEntities *result, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSMutableArray *lines = [NSMutableArray array];
		for (TDTextEntity *entity in markup)
			[lines addObject:[NSString stringWithFormat:@"%@ %@",
								 [strongSelf entityKindNameOf:entity],
								 [strongSelf fragmentOf:plainText entity:entity]]];
		if (!error)
			for (TDTextEntity *entity in result.entities)
				[lines addObject:[NSString stringWithFormat:@"%@ %@",
									 [strongSelf entityKindNameOf:entity],
									 [strongSelf fragmentOf:plainText entity:entity]]];
		[strongSelf showAlertTitle:plainText
				   message:(lines.count ? [lines componentsJoinedByString:@"\n"]
										: TGStr_Chat_NoFormattingInThisText())];
	}];
}

- (NSString *)entityKindNameOf:(TDTextEntity *)entity {
	switch (entity.type.kind) {
		case TDTextEntityTypeKindTextEntityTypeBankCardNumber: return @"BankCardNumber";
		case TDTextEntityTypeKindTextEntityTypeBlockQuote: return @"BlockQuote";
		case TDTextEntityTypeKindTextEntityTypeBold: return @"Bold";
		case TDTextEntityTypeKindTextEntityTypeBotCommand: return @"BotCommand";
		case TDTextEntityTypeKindTextEntityTypeCashtag: return @"Cashtag";
		case TDTextEntityTypeKindTextEntityTypeCode: return @"Code";
		case TDTextEntityTypeKindTextEntityTypeCustomEmoji: return @"CustomEmoji";
		case TDTextEntityTypeKindTextEntityTypeDateTime: return @"DateTime";
		case TDTextEntityTypeKindTextEntityTypeEmailAddress: return @"EmailAddress";
		case TDTextEntityTypeKindTextEntityTypeExpandableBlockQuote: return @"ExpandableBlockQuote";
		case TDTextEntityTypeKindTextEntityTypeHashtag: return @"Hashtag";
		case TDTextEntityTypeKindTextEntityTypeItalic: return @"Italic";
		case TDTextEntityTypeKindTextEntityTypeMediaTimestamp: return @"MediaTimestamp";
		case TDTextEntityTypeKindTextEntityTypeMention: return @"Mention";
		case TDTextEntityTypeKindTextEntityTypeMentionName: return @"MentionName";
		case TDTextEntityTypeKindTextEntityTypePhoneNumber: return @"PhoneNumber";
		case TDTextEntityTypeKindTextEntityTypePre: return @"Pre";
		case TDTextEntityTypeKindTextEntityTypePreCode: return @"PreCode";
		case TDTextEntityTypeKindTextEntityTypeSpoiler: return @"Spoiler";
		case TDTextEntityTypeKindTextEntityTypeStrikethrough: return @"Strikethrough";
		case TDTextEntityTypeKindTextEntityTypeTextUrl: return @"TextUrl";
		case TDTextEntityTypeKindTextEntityTypeTonAddress: return @"TonAddress";
		case TDTextEntityTypeKindTextEntityTypeUnderline: return @"Underline";
		case TDTextEntityTypeKindTextEntityTypeUrl: return @"Url";
		case TDTextEntityTypeKindUnknown: return @"text";
	}
	return @"text";
}

- (NSString *)fragmentOf:(NSString *)text entity:(TDTextEntity *)entity {
	NSInteger offset = entity.offset;
	NSInteger length = entity.length;
	if (offset < 0 || length <= 0 || offset + length > text.length)
		return @"";
	return [text substringWithRange:NSMakeRange(offset, length)];
}
@end
