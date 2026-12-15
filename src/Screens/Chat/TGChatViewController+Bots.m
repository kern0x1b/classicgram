#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+TDSenders.h"
#import "TGClient+ChatStore.h"
#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TDError.h"
#import "TGClient+Contacts.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"
#import "TGClient+ChatManagement.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGClient+Bots.h"
#import "TGBotService.h"
#import "TGInlineResultItem.h"
#import "TGMessageModel.h"
#import "TGClient+Search.h"
#import "TGClient+WebLinks.h"
#import "TGLocalization.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGAlertView.h"
#import "TGForwardPicker.h"
#import "TGBotCommandsViewController.h"
#import "TGSimilarBotsController.h"
#import "TGSimilarBotsScreenBridge.h"
#import "TGStarsViewController.h"
#import "TGWebAppViewController.h"
#import "TGWebAppService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGGroupService.h"
#import "TGMessageService.h"

typedef NS_ENUM(NSInteger, TGBotReplyMode) {
	TGBotReplyModeNone,
	TGBotReplyModeRemove,
	TGBotReplyModeForceReply,
	TGBotReplyModeShow,
};

static TGBotReplyMode TGBotReplyModeOf(TDReplyMarkup *markup) {
	if (!markup)
		return TGBotReplyModeNone;
	switch (markup.kind) {
		case TDReplyMarkupKindReplyMarkupRemoveKeyboard:
			return TGBotReplyModeRemove;
		case TDReplyMarkupKindReplyMarkupForceReply:
			return TGBotReplyModeForceReply;
		case TDReplyMarkupKindReplyMarkupShowKeyboard:
			return TGBotReplyModeShow;
		case TDReplyMarkupKindReplyMarkupInlineKeyboard:
		case TDReplyMarkupKindUnknown:
			return TGBotReplyModeNone;
	}
}

static NSString *TGBotForceReplyPlaceholder(TDReplyMarkup *markup) {
	if (TGBotReplyModeOf(markup) != TGBotReplyModeForceReply)
		return nil;
	return ((TDReplyMarkupForceReply *)markup).inputFieldPlaceholder;
}

static NSDictionary *TGBotReplyButtonPresentation(TDKeyboardButton *button) {
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"text"] = button.text;
	out[@"kind"] = @"unsupported";
	out[@"replyKeyboard"] = @YES;
	TDKeyboardButtonType *type = button.type;
	if (!type)
		return out;

	switch (type.kind) {
		case TDKeyboardButtonTypeKindKeyboardButtonTypeText: {
			out[@"kind"] = @"text";
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestPhoneNumber: {
			out[@"kind"] = @"requestPhoneNumber";
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestLocation: {
			out[@"kind"] = @"requestLocation";
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestPoll: {
			TDKeyboardButtonTypeRequestPoll *poll = (TDKeyboardButtonTypeRequestPoll *)type;
			out[@"kind"] = @"requestPoll";
			out[@"forceQuiz"] = @(poll.forceQuiz);
			out[@"forceRegular"] = @(poll.forceRegular);
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestUsers: {
			TDKeyboardButtonTypeRequestUsers *users = (TDKeyboardButtonTypeRequestUsers *)type;
			out[@"kind"] = @"requestUsers";
			out[@"buttonId"] = @(users.identifier);
			out[@"maxQuantity"] = @(users.maxQuantity);
			out[@"userIsBot"] = users.restrictUserIsBot ? @(users.userIsBot) : @NO;
			out[@"userIsPremium"] = users.restrictUserIsPremium ? @(users.userIsPremium) : @NO;
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestChat: {
			TDKeyboardButtonTypeRequestChat *chat = (TDKeyboardButtonTypeRequestChat *)type;
			out[@"kind"] = @"requestChat";
			out[@"buttonId"] = @(chat.identifier);
			out[@"chatIsChannel"] = @(chat.chatIsChannel);
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeWebApp: {
			out[@"kind"] = @"webApp";
			out[@"url"] = ((TDKeyboardButtonTypeWebApp *)type).url;
			break;
		}
		case TDKeyboardButtonTypeKindKeyboardButtonTypeRequestManagedBot:
		case TDKeyboardButtonTypeKindUnknown:
			break;
	}
	return out;
}

static NSArray *TGBotReplyKeyboardRows(TDReplyMarkup *markup) {
	if (TGBotReplyModeOf(markup) != TGBotReplyModeShow)
		return @[];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSArray<TDKeyboardButton *> *typedRow in ((TDReplyMarkupShowKeyboard *)markup).rows) {
		NSMutableArray *row = [NSMutableArray array];
		for (TDKeyboardButton *button in typedRow)
			[row addObject:TGBotReplyButtonPresentation(button)];
		if (row.count > 0)
			[rows addObject:row];
	}
	return rows;
}

@implementation TGChatViewController (Bots)

#pragma mark - bots

- (int64_t)botChatUserId {
	return (!self.group && self.chatId > 0 &&
			   self.chatId != [TGSettingsService savedMessagesChatId])
		? self.chatId
		: 0;
}

- (void)detectBotChat {
	int64_t botId = [self botChatUserId];
	if (!botId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService userFullInfoWithUserId:botId completion:^(TDUserFullInfo *full, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			return;
		strongSelf.chatIsWithBot = (full.botInfo != nil);
		strongSelf.chatCanReceiveGift = (full.botInfo == nil);
	}];
}

- (void)detectGiftEligibility {
	if (!self.group)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatService canSendInChat:self.chatId completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (strongSelf && !error)
			strongSelf.chatCanReceiveGift = isChannel;
	}];
}

- (void)detectGroupBotCommands {
	if (!self.group)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGGroupService botCommandsInGroup:chatId completion:^(NSArray *bots, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!error)
			strongSelf.groupBotCommandGroups = bots;
	}];
}

- (void)prefetchRecentInlineBots {
	if (self.recentInlineBotList)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService recentInlineBotsWithCompletion:^(NSArray *bots, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.recentInlineBotList || error)
			return;
		strongSelf.recentInlineBotList = bots;
	}];
}

- (void)showBotMenu {
	int64_t botId = [self botChatUserId];
	if (!botId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGBotService canBotSendMessages:botId completion:^(TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSMutableArray *actions = [NSMutableArray array];
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Chat_Commands() handler:^{
			[strongSelf runBotMenu:TGStr_Chat_Commands()];
		}]];
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Bot_DescriptionTitle() handler:^{
			[strongSelf runBotMenu:TGStr_Bot_DescriptionTitle()];
		}]];
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Chat_BotMenuButton() handler:^{
			[strongSelf runBotMenu:TGStr_Chat_BotMenuButton()];
		}]];
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Chat_StartBot() handler:^{
			[strongSelf runBotMenu:TGStr_Chat_StartBot()];
		}]];
		[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_PeerInfo_PaneRecommendedBots() handler:^{
			[strongSelf runBotMenu:TGStr_PeerInfo_PaneRecommendedBots()];
		}]];
		if (error)
			[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Chat_AllowMessagesFromThisBot() handler:^{
				[strongSelf runBotMenu:TGStr_Chat_AllowMessagesFromThisBot()];
			}]];
		TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Attachment_Bot() actions:actions actionBlock:nil target:nil];
		[sheet tg_showFromRect:CGRectMake(0, 0, 41, kInputHeight) inView:strongSelf.inputBar];
	}];
}

- (void)runBotMenu:(NSString *)chosen {
	int64_t botId = [self botChatUserId];
	if (!botId)
		return;
	__weak typeof(self) weakSelf = self;

	if ([chosen isEqualToString:TGStr_Chat_Commands()]) {
		NSString *typed = [self composerText];
		void (^show)(NSArray *, TDError *) = ^(NSArray *commands, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotRunAction() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			[strongSelf tgb_presentBotCommandsList:commands];
		};
		if ([typed hasPrefix:@"/"] && typed.length > 1)
			[TGBotService botCommandsForUser:botId matchingPrefix:typed
									   completion:show];
		else
			[TGBotService botCommandsForUser:botId completion:show];
		return;
	}

	if ([chosen isEqualToString:TGStr_Bot_DescriptionTitle()]) {
		[TGBotService userFullInfoWithUserId:botId completion:^(TDUserFullInfo *full, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotRunAction() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			TDBotInfo *info = full.botInfo;
			if (!info)
				return;
			NSString *description = info.descriptionValue;
			if (!description.length)
				description = info.shortDescription;
			NSInteger commandCount = info.commands.count;
			NSMutableString *body = [NSMutableString string];
			[body appendString:(description.length ? description : TGStr_Chat_NoBotDescription())];
			if (commandCount)
				[body appendString:TGStr_Chat_BotCommandCountSuffix((long)commandCount)];
			[strongSelf showAlertTitle:(strongSelf.chatTitle ?: TGStr_Attachment_Bot()) message:body];
		}];
		return;
	}

	if ([chosen isEqualToString:TGStr_Chat_BotMenuButton()]) {
		[TGBotService menuButtonWithUserId:botId completion:^(TDBotMenuButton *button, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotRunAction() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			NSString *url = button.url;
			if (!url.length) {
				[strongSelf runBotMenu:TGStr_Chat_Commands()];
				return;
			}
			[strongSelf tgb_openWebAppURL:url botUserId:botId];
		}];
		return;
	}

	if ([chosen isEqualToString:TGStr_Chat_StartBot()]) {
		[TGBotService startBot:botId inChat:self.chatId parameter:nil
						 completion:^(TDError *error) {
							 TGChatViewController *strongSelf = weakSelf;
							 if (!strongSelf)
								 return;
							 if (error) {
								 [strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotRunAction() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
								 return;
							 }
						 }];
		return;
	}

	if ([chosen isEqualToString:TGStr_PeerInfo_PaneRecommendedBots()]) {
		TGSimilarBotsController *list = [[TGSimilarBotsController alloc] initWithBridge:[[TGSimilarBotsScreenBridge alloc] initWithBotUserId:botId]];
		list.onPick = ^(id<TGSimilarBotsItem> bot) {
			[weakSelf openBotWithUserId:bot.userId title:bot.title];
		};
		[self.navigationController pushViewController:list animated:YES];
		return;
	}

	if ([chosen isEqualToString:TGStr_Chat_AllowMessagesFromThisBot()]) {
		NSString *botTitle = self.chatTitle ?: TGStr_Attachment_Bot();
		__block __weak TGAlertView *weakAlert = nil;
		TGAlertView *ask = [[TGAlertView alloc] initWithTitle:botTitle
													  message:TGStr_WebApp_AllowWriteConfirmation(botTitle)
											cancelButtonTitle:TGStr_Common_Cancel()
												okButtonTitle:TGStr_WebApp_EmojiPermission_Allow()
											  completionBlock:^(bool okButtonPressed) {
												  [weakSelf handleAllowBotAlert:weakAlert okButtonPressed:okButtonPressed];
											  }];
		weakAlert = ask;
		[ask show];
	}
}

- (void)openBotWithUserId:(int64_t)userId title:(NSString *)name {
	if (!userId)
		return;
	int64_t sourceBotId = [self botChatUserId];
	if (sourceBotId)
		[TGBotService openSimilarBotWithBotUserId:userId openedBotUserId:sourceBotId completion:nil];
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t openedChatId, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!openedChatId) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_UserNotFound() message:nil];
			return;
		}
		[strongSelf openChatId:openedChatId title:name isGroup:NO];
	}];
}

- (void)tgb_presentBotCommandsList:(NSArray *)commands {
	if (!commands.count)
		return;
	__weak typeof(self) weakSelf = self;
	TGBotCommandsViewController *list = [[TGBotCommandsViewController alloc] initWithCommands:commands onPick:^(NSString *command) {
		TGChatViewController *innerSelf = weakSelf;
		if (!innerSelf || !command.length)
			return;
		innerSelf.input.text = [NSString stringWithFormat:@"/%@", command];
		[innerSelf inputChanged];
		[innerSelf sendTapped];
	}];
	[self.navigationController pushViewController:list animated:YES];
}

- (void)showGroupBotCommandsMenu {
	NSArray *bots = self.groupBotCommandGroups;
	if (!bots.count)
		return;
	if (bots.count == 1) {
		[self tgb_presentBotCommandsList:bots.firstObject[@"commands"]];
		return;
	}
	NSMutableArray *actions = [NSMutableArray array];
	for (NSInteger i = 0; i < (NSInteger)bots.count; i++) {
		NSString *name = bots[i][@"name"] ?: TGStr_Attachment_Bot();
		[actions addObject:[TGActionSheetAction actionWithTitle:name handler:^{
			[self runGroupBotCommandsPick:i];
		}]];
	}
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Chat_Commands() actions:actions actionBlock:nil target:nil];
	[sheet tg_showFromRect:CGRectMake(0, 0, 41, kInputHeight) inView:self.inputBar];
}

- (void)runGroupBotCommandsPick:(NSInteger)index {
	NSArray *bots = self.groupBotCommandGroups;
	if (index < 0 || index >= (NSInteger)bots.count)
		return;
	[self tgb_presentBotCommandsList:bots[index][@"commands"]];
}

#pragma mark - bot keyboards

- (NSArray *)botButtonsForMessage:(TGMessagePresentation *)m {
	NSMutableArray *flat = [NSMutableArray array];
	for (NSArray *row in [TGMessageService inlineKeyboardRowsForMessage:m.message])
		for (NSDictionary *button in row)
			if ([button isKindOfClass:NSDictionary.class])
				[flat addObject:button];

	for (NSArray *row in TGBotReplyKeyboardRows(m.message.replyMarkup))
		[flat addObjectsFromArray:row];
	return flat;
}

- (BOOL)tgb_beginForceReplyToMessage:(TGMessagePresentation *)m {
	int64_t messageId = m.message.identifier;
	if (!messageId)
		return NO;
	[self setComposeMode:TGComposeModeReply messageId:messageId];
	[self.sendButton setTitle:TGStr_MediaPicker_Send() forState:UIControlStateNormal];
	NSString *bodyText = [self textOf:m];
	[self showComposeBanner:TGStr_Chat_ReplyPanel_ReplyTo(bodyText.length ? bodyText : (TGMessageKindLabel(m.kind) ?: TGStr_Message_Generic()))];
	NSString *placeholder = TGBotForceReplyPlaceholder(m.message.replyMarkup);
	if (placeholder.length)
		self.inputPlaceholder.text = placeholder;
	[self.input becomeFirstResponder];
	return YES;
}

- (BOOL)offerBotButtonsForRow:(NSInteger)row message:(TGMessagePresentation *)m {
	NSArray *buttons = [self botButtonsForMessage:m];
	if (!buttons.count) {
		if (TGBotReplyModeOf(m.message.replyMarkup) == TGBotReplyModeForceReply)
			return [self tgb_beginForceReplyToMessage:m];
		return NO;
	}

	self.botButtons = buttons;
	self.botButtonsMessageId = m.message.identifier;
	self.botButtonsBotUserId = [self tgb_botUserIdForMessage:m];
	self.botButtonsMessageInvoicePaid = [m.message.content isKindOfClass:TDMessageInvoice.class] &&
		((TDMessageInvoice *)m.message.content).receiptMessageId != 0;
	self.botButtonsRow = row;

	NSMutableArray *actions = [NSMutableArray array];
	NSInteger shown = MIN((NSUInteger)8, buttons.count);
	for (NSInteger i = 0; i < shown; i++) {
		NSString *text = buttons[i][@"text"];
		[actions addObject:[TGActionSheetAction actionWithTitle:(text.length ? text : TGStr_Chat_Button()) handler:^{
			[self runBotButtonAtIndex:i];
		}]];
	}
	[actions addObject:[TGActionSheetAction actionWithTitle:TGStr_Chat_MessageActions() handler:^{
		[self runBotButtonAtIndex:shown];
	}]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Chat_BotButtons() actions:actions actionBlock:nil target:nil];
	NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:0];
	UITableViewCell *cell = [self.table cellForRowAtIndexPath:path];
	[sheet tg_showFromRect:cell.frame inView:self.table];
	return YES;
}

- (void)tgb_openKeyboardWebAppURL:(NSString *)url botUserId:(int64_t)botUserId {
	__weak typeof(self) weakSelf = self;
	[TGWebAppService webAppUrlForBot:botUserId
								   url:url
								 theme:[TGWebAppViewController themeParameters]
							completion:^(NSString *webAppUrl, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotOpenWebApp() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		[TGWebAppViewController presentURLString:webAppUrl launchId:0 fromViewController:strongSelf
								openTelegramLink:^(NSString *urlString) { [weakSelf openLink:urlString anchorRect:CGRectZero anchorView:nil]; }];
	}];
}

- (void)tgb_openWebAppURL:(NSString *)url botUserId:(int64_t)botUserId {
	__weak typeof(self) weakSelf = self;
	[TGWebAppService openWebAppInChat:self.chatId
							  botUserId:botUserId
									url:url
								  theme:[TGWebAppViewController themeParameters]
							 completion:^(int64_t launchId, NSString *webAppUrl, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotOpenWebApp() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		[TGWebAppViewController presentURLString:webAppUrl launchId:launchId fromViewController:strongSelf
								openTelegramLink:^(NSString *urlString) { [weakSelf openLink:urlString anchorRect:CGRectZero anchorView:nil]; }];
	}];
}

- (void)runBotButtonAtIndex:(NSInteger)index {
	NSInteger shown = MIN((NSUInteger)8, self.botButtons.count);
	if (index < 0 || index >= (NSInteger)shown) {
		[self showActionsSheetForRow:self.botButtonsRow];
		return;
	}
	NSDictionary *button = self.botButtons[index];
	NSString *kind = button[@"kind"];
	int64_t messageId = self.botButtonsMessageId;
	__weak typeof(self) weakSelf = self;

	if ([button[@"replyKeyboard"] boolValue]) {
		[self runReplyKeyboardButton:button messageId:messageId];
		return;
	}

	if ([kind isEqualToString:@"url"]) {
		CGRect buttonRowRect = [self.table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:self.botButtonsRow inSection:0]];
		[self openLink:button[@"url"] anchorRect:buttonRowRect anchorView:self.table];
		return;
	}

	if ([kind isEqualToString:@"webApp"]) {
		[self tgb_openWebAppURL:button[@"url"] botUserId:self.botButtonsBotUserId];
		return;
	}

	if ([kind isEqualToString:@"loginUrl"]) {
		[self tgb_runLoginUrlButton:button];
		return;
	}

	if ([kind isEqualToString:@"buy"]) {
		if (self.botButtonsMessageInvoicePaid)
			[TGStarsViewController presentReceiptForMessage:messageId chat:self.chatId fromViewController:self];
		else
			[TGStarsViewController presentInvoiceForMessage:messageId chat:self.chatId fromViewController:self];
		return;
	}

	if ([kind isEqualToString:@"copyText"]) {
		NSString *text = button[@"copyText"] ?: button[@"text"];
		if (!text.length)
			return;
		[UIPasteboard generalPasteboard].string = text;
		[TGSnackbar showInView:self.view text:TGStr_Conversation_TextCopied() seconds:3 onCommit:nil];
		return;
	}

	if ([kind isEqualToString:@"switchInline"]) {
		NSString *query = button[@"query"];
		NSString *target = button[@"target"];
		TGMessagePresentation *sourceMessage = [self messageAtRow:self.botButtonsRow];
		int64_t botUserId = [self tgb_botUserIdForMessage:sourceMessage];
		NSString *botUsername = botUserId ? [TGContactsService usernameForUserId:botUserId] : nil;
		NSString *composedText = botUsername.length
			? [NSString stringWithFormat:@"@%@ %@", botUsername, query]
			: query;
		if (![target isEqualToString:@"chosen"] && ![target isEqualToString:@"link"]) {
			self.input.text = composedText;
			[self inputChanged];
			[self.input becomeFirstResponder];
			return;
		}
		[self tgb_pickChatForSwitchInlineQuery:composedText];
		return;
	}

	if ([kind isEqualToString:@"user"]) {
		int64_t userId = [button[@"userId"] longLongValue];
		[self openProfileForUserId:userId];
		return;
	}

	if ([kind isEqualToString:@"callbackWithPassword"]) {
		self.pendingCallbackButton = button;
		__block __weak TGAlertView *weakAlert = nil;
		TGAlertView *ask = [[TGAlertView alloc] initWithTitle:(button[@"text"] ?: TGStr_LoginPassword_PasswordPlaceholder())
													  message:TGStr_OwnershipTransfer_EnterPasswordText()
											cancelButtonTitle:TGStr_Common_Cancel()
												okButtonTitle:TGStr_MediaPicker_Send()
											  completionBlock:^(bool okButtonPressed) {
												  [weakSelf handleBotPasswordAlert:weakAlert okButtonPressed:okButtonPressed];
											  }];
		weakAlert = ask;
		ask.alertViewStyle = UIAlertViewStyleSecureTextInput;
		[ask show];
		return;
	}

	if ([kind isEqualToString:@"callbackGame"]) {
		[self showAlertTitle:TGStr_Alert_Title_GamesNotSupported() message:nil];
		return;
	}

	if ([kind isEqualToString:@"callback"]) {
		[TGBotService pressCallbackButton:button
								   inChat:self.chatId
								  message:messageId
							   completion:^(TDCallbackQueryAnswer *answer, TDError *error) {
								   TGChatViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (!answer) {
									   [strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotRunAction() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
									   return;
								   }
								   [strongSelf showCallbackAnswer:answer];
							   }];
		return;
	}
}

- (int64_t)tgb_botUserIdForMessage:(TGMessagePresentation *)m {
	int64_t viaBotId = m.message.viaBotUserId;
	if (viaBotId != 0)
		return viaBotId;
	return TGMessageSenderUserId(m);
}

- (void)tgb_runLoginUrlButton:(NSDictionary *)button {
	int64_t buttonId = [button[@"buttonId"] longLongValue];
	int64_t messageId = self.botButtonsMessageId;
	int64_t chatId = self.chatId;
	NSString *fallbackUrl = button[@"url"];
	__weak typeof(self) weakSelf = self;
	[TGBotService loginUrlInfoForButton:buttonId
								   inMessage:messageId
									  inChat:chatId
								  completion:^(TDLoginUrlInfo *info, TDError *error) {
									  TGChatViewController *strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  if (!info) {
										  [strongSelf openLink:fallbackUrl anchorRect:CGRectZero anchorView:nil];
										  return;
									  }
									  if (info.kind == TDLoginUrlInfoKindLoginUrlInfoOpen && ((TDLoginUrlInfoOpen *)info).skipConfirmation) {
										  [strongSelf openLink:((TDLoginUrlInfoOpen *)info).url anchorRect:CGRectZero anchorView:nil];
										  return;
									  }
									  [strongSelf tgb_confirmLoginUrl:info
															 buttonId:buttonId
															messageId:messageId
															   chatId:chatId
														  fallbackUrl:fallbackUrl];
								  }];
}

- (void)tgb_confirmLoginUrl:(TDLoginUrlInfo *)info
				   buttonId:(int64_t)buttonId
				  messageId:(int64_t)messageId
					 chatId:(int64_t)chatId
				fallbackUrl:(NSString *)fallbackUrl {
	NSString *domain = nil;
	int64_t botUserId = 0;
	BOOL allowWrite = NO;
	if (info.kind == TDLoginUrlInfoKindLoginUrlInfoRequestConfirmation) {
		TDLoginUrlInfoRequestConfirmation *confirmation = (TDLoginUrlInfoRequestConfirmation *)info;
		domain = confirmation.domain;
		botUserId = confirmation.botUserId;
		allowWrite = confirmation.requestWriteAccess;
	}
	if (!domain.length)
		domain = fallbackUrl;
	NSString *botName = [TGContactsService nameForUserId:botUserId] ?: TGStr_Attachment_Bot();
	NSMutableString *message = [NSMutableString stringWithString:TGStr_Conversation_OpenBotLinkLogin(domain, botName)];
	if (allowWrite)
		[message appendFormat:@"\n\n%@", TGStr_WebApp_AllowWriteConfirmation(botName)];

	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_AuthConfirmation_LogIn()
				  message:message
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_AuthConfirmation_LogIn()
		  completionBlock:^(bool okButtonPressed) {
			  TGChatViewController *strongSelf = weakSelf;
			  if (!strongSelf || !okButtonPressed)
				  return;
			  [TGBotService loginUrlForButton:buttonId
										 inMessage:messageId
											inChat:chatId
								  allowWriteAccess:allowWrite
										completion:^(NSString *url, TDError *error) {
											TGChatViewController *innerSelf = weakSelf;
											if (!innerSelf)
												return;
											[innerSelf openLink:url.length ? url : fallbackUrl anchorRect:CGRectZero anchorView:nil];
										}];
		  }];
	[alert show];
}

- (void)tgb_pickChatForSwitchInlineQuery:(NSString *)query {
	TGForwardPicker *picker = [[TGForwardPicker alloc] init];
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(NSArray *chatIds) {
		int64_t pickedChatId = [[chatIds firstObject] longLongValue];
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !pickedChatId)
			return;
		TDChat *chat = nil;
		for (TDChat *candidate in [TGSettingsService chats]) {
			if (candidate.identifier == pickedChatId) {
				chat = candidate;
				break;
			}
		}
		NSString *title = chat.title.length ? chat.title : TGStr_ChatList_UnnamedChat();
		BOOL isGroup = TGChatIsGroup(chat);
		[strongSelf openChatId:pickedChatId
						 title:title
					   isGroup:isGroup
				  focusMessage:0
					completion:^(TGChatViewController *target) {
						target.input.text = query;
						[target inputChanged];
						[target.input becomeFirstResponder];
					}];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)showCallbackAnswer:(TDCallbackQueryAnswer *)answer {
	if (!answer)
		return;
	NSString *url = answer.url;
	if (url.length) {
		[self openLink:url anchorRect:CGRectZero anchorView:nil];
		return;
	}
	NSString *text = answer.text;
	if (!text.length) {
		[TGSnackbar showInView:self.view text:TGStr_Common_Done() seconds:2 onCommit:nil];
		return;
	}
	if (answer.showAlert) {
		NSString *botName = [TGContactsService nameForUserId:self.botButtonsBotUserId] ?: TGStr_Attachment_Bot();
		[self showAlertTitle:botName message:text];
	} else
		[TGSnackbar showInView:self.view text:text seconds:3 onCommit:nil];
}

- (void)runReplyKeyboardButton:(NSDictionary *)button messageId:(int64_t)messageId {
	NSString *kind = button[@"kind"];

	if (!kind.length || [kind isEqualToString:@"text"]) {
		NSString *text = button[@"text"];
		if (!text.length)
			return;
		self.input.text = text;
		[self inputChanged];
		[self sendTapped];
		return;
	}

	if ([kind isEqualToString:@"requestLocation"]) {
		__weak typeof(self) weakSelf = self;
		__block __weak TGAlertView *weakAlert = nil;
		TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Conversation_ShareBotLocationConfirmationTitle()
													  message:TGStr_Conversation_ShareBotLocationConfirmation()
											cancelButtonTitle:TGStr_Common_Cancel()
												okButtonTitle:TGStr_Common_OK()
											  completionBlock:^(bool okButtonPressed) {
												  [weakSelf handleBotRequestLocationAlert:weakAlert okButtonPressed:okButtonPressed];
											  }];
		weakAlert = ask;
		[ask show];
		return;
	}

	if ([kind isEqualToString:@"requestPhoneNumber"]) {
		__weak typeof(self) weakSelf = self;
		__block __weak TGAlertView *weakAlert = nil;
		TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Conversation_ShareBotContactConfirmationTitle()
													  message:TGStr_Conversation_ShareBotContactConfirmation()
											cancelButtonTitle:TGStr_Common_Cancel()
												okButtonTitle:TGStr_Conversation_ShareMyPhoneNumber()
											  completionBlock:^(bool okButtonPressed) {
												  [weakSelf handleBotRequestPhoneAlert:weakAlert okButtonPressed:okButtonPressed];
											  }];
		weakAlert = ask;
		[ask show];
		return;
	}

	if ([kind isEqualToString:@"requestPoll"]) {
		[self showPollComposer];
		return;
	}

	if ([kind isEqualToString:@"webApp"]) {
		[self tgb_openKeyboardWebAppURL:button[@"url"] botUserId:self.botButtonsBotUserId];
		return;
	}

	if ([kind isEqualToString:@"requestUsers"] || [kind isEqualToString:@"requestChat"]) {
		self.sharePickerKind = kind;
		self.sharePickerButtonId = [button[@"buttonId"] integerValue];
		self.sharePickerMessageId = messageId;
		TGForwardPicker *picker = [[TGForwardPicker alloc] init];
		BOOL requestsChannel = [kind isEqualToString:@"requestChat"] && [button[@"chatIsChannel"] boolValue];
		picker.requiredKind = [kind isEqualToString:@"requestUsers"]
			? @"user"
			: (requestsChannel ? @"channel" : @"group");
		__weak typeof(self) weakSelf = self;
		picker.onPicked = ^(NSArray *chatIds) {
			[weakSelf completeShareWithChatId:[[chatIds firstObject] longLongValue]];
		};
		[self.navigationController pushViewController:picker animated:YES];
		return;
	}
}

- (void)completeShareWithChatId:(int64_t)pickedChatId {
	if (!pickedChatId || !self.sharePickerKind.length)
		return;

	NSString *kind = self.sharePickerKind;
	self.sharePickerKind = nil;
	__weak typeof(self) weakSelf = self;
	void (^completion)(TDError *) = ^(TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_Bot_CouldNotShare() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
	};

	if ([kind isEqualToString:@"requestUsers"]) {
		[TGBotService shareUsers:@[ @(pickedChatId) ]
						withBotButton:self.sharePickerButtonId
							   inChat:self.chatId
							  message:self.sharePickerMessageId
						   completion:completion];
	} else {
		[TGBotService shareChat:pickedChatId
					   withBotButton:self.sharePickerButtonId
							  inChat:self.chatId
							 message:self.sharePickerMessageId
						  completion:completion];
	}
}

#pragma mark - inline bots

- (void)runInlineQueryForBot:(int64_t)botId query:(NSString *)query offset:(NSString *)offset {
	NSInteger generation = self.inlineQueryGeneration;
	BOOL isLoadMore = offset.length > 0;
	if (isLoadMore)
		self.inlineQueryLoadingMore = YES;
	__weak typeof(self) weakSelf = self;
	[TGBotService inlineQueryResultsWithBotUserId:botId
										   chatId:self.chatId
											query:query
										   offset:offset
									   completion:^(TDInlineQueryResults *results, TDError *error) {
										   TGChatViewController *strongSelf = weakSelf;
										   if (!strongSelf)
											   return;
										   if (isLoadMore)
											   strongSelf.inlineQueryLoadingMore = NO;
										   if (generation != strongSelf.inlineQueryGeneration)
											   return;
										   if (error) {
											   if (!isLoadMore)
												   [strongSelf clearInlineBotQuery];
											   return;
										   }
										   TDInlineQueryResultsButtonType *buttonType = results.button.type;
										   BOOL startBot = buttonType && buttonType.kind == TDInlineQueryResultsButtonTypeKindInlineQueryResultsButtonTypeStartBot;
										   TDInlineQueryResultsButtonTypeStartBot *startType = startBot ? (TDInlineQueryResultsButtonTypeStartBot *)buttonType : nil;
										   NSString *buttonText = startBot ? results.button.text : nil;
										   strongSelf.inlineQueryId = @(results.inlineQueryId);
										   strongSelf.inlineQueryBotId = botId;
										   strongSelf.inlineQueryNextOffset = results.nextOffset;
										   strongSelf.inlineQueryButtonParameter = buttonText.length ? startType.parameter : nil;
										   NSArray *items = [TGInlineResultItem itemsForResults:results.results];
										   if (isLoadMore)
											   [strongSelf appendInlineQueryResults:items];
										   else
											   [strongSelf showInlineQueryResults:items buttonText:buttonText];
									   }];
}

@end
