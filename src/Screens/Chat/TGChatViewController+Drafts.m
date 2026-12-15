#import "TGChatViewController.h"
#import "TGAutoDelete.h"
#import "TGChatManagementService.h"
#import "TGNotificationCatalog.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGPopupMenu.h"
#import "TGClient+SecretChats.h"
#import "TGClient+ChatManagement.h"
#import "TGChatService.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Premium.h"
#import "TGSendAsPremiumGuard.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"

@implementation TGChatViewController (Drafts)

#pragma mark - drafts

- (void)restoreDraft {
	if (self.draftRestored)
		return;
	self.draftRestored = YES;
	[self fetchAndApplyDraftIfComposerEmpty];
}

- (void)chatDraftChanged:(TGChatDraftDidChangePayload *)payload {
	if (payload.chatId != self.chatId)
		return;
	[self fetchAndApplyDraftIfComposerEmpty];
}

- (void)fetchAndApplyDraftIfComposerEmpty {
	__weak typeof(self) weakSelf = self;
	[TGMessageService draftForChat:self.chatId
							  thread:self.threadId
				 directMessagesTopic:self.directMessagesTopicId
						  savedTopic:self.savedTopicId
						 completion:^(NSString *text, int64_t replyToId, NSArray *customEmojiRuns,
							 NSArray *mentionRuns, NSString *quoteText, NSArray *quoteEntities,
							 NSInteger quotePosition) {
							 TGChatViewController *strongSelf = weakSelf;
							 if (!strongSelf || (!text.length && replyToId == 0))
								 return;

							 BOOL composerWasEmpty = !strongSelf.input.text.length;

							 if (text.length && composerWasEmpty) {
								 strongSelf.input.text = text;
								 [strongSelf inputChanged];

								 strongSelf.pendingCustomEmojiRuns = [customEmojiRuns mutableCopy] ?: [NSMutableArray array];
								 strongSelf.pendingMentionRuns = [mentionRuns mutableCopy] ?: [NSMutableArray array];
								 [strongSelf refreshComposerCustomEmojiOverlay];
							 }

							 if (replyToId != 0 && strongSelf.replyToId == 0 && composerWasEmpty) {
								 strongSelf.replyToId = replyToId;
								 strongSelf.replyQuoteText = quoteText;
								 strongSelf.replyQuoteEntities = quoteEntities;
								 strongSelf.replyQuotePosition = quotePosition;
								 [strongSelf showComposeBanner:(quoteText.length
									 ? TGStr_Chat_ReplyPanel_ReplyTo(quoteText)
									 : TGStr_Chat_ReplyPanel_ReplyToMessage())];
							 }
						 }];
}

- (void)flushDraftOnAppState {
	[self saveDraft];
}

- (void)saveDraft {
	if (self.editingId != 0)
		return;
	NSString *text = self.input.text;
	NSArray *customEmojiEntities = [self customEmojiEntitiesForOriginalText:text sentAsText:text];
	NSArray *mentionEntities = [self mentionNameEntitiesForOriginalText:text sentAsText:text];
	NSMutableArray *entities = [NSMutableArray array];
	if (customEmojiEntities.count > 0)
		[entities addObjectsFromArray:customEmojiEntities];
	if (mentionEntities.count > 0)
		[entities addObjectsFromArray:mentionEntities];
	[TGMessageService setDraftText:text
						   entities:entities
							replyTo:self.replyToId
						  quoteText:self.replyQuoteText
					  quoteEntities:self.replyQuoteEntities
					  quotePosition:self.replyQuotePosition
							 inChat:self.chatId
							 thread:self.threadId
				directMessagesTopic:self.directMessagesTopicId
						 savedTopic:self.savedTopicId];
}

#pragma mark - send options

- (void)sendHeld:(UILongPressGestureRecognizer *)hold {
	if (hold.state != UIGestureRecognizerStateBegan || self.postingBlocked)
		return;

	BOOL hasText = [self.input.text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]].length > 0;
	BOOL reminders = [self isRemindersChat];

	NSMutableArray *titles = [NSMutableArray array];
	NSMutableArray *options = [NSMutableArray array];
	void (^addOption)(NSString *, TGChatSendOption) = ^(NSString *title, TGChatSendOption option) {
		[titles addObject:title];
		[options addObject:@(option)];
	};
	if (hasText)
		addOption(TGStr_Conversation_SendMessage_SendSilently(), TGChatSendOptionSilently);
	if ([self allowsViewOnceMedia]) {
		NSString *viewOnce = self.sendMediaOnce ? TGStr_Chat_KeepMediaInTheChat()
												: TGStr_MediaPicker_Timer_ViewOnce();
		addOption(viewOnce, TGChatSendOptionViewOnce);
		NSString *timer = self.pendingSelfDestructSeconds > 0
			? TGStr_Chat_SelfDestructTimer([TGAutoDelete autoDeleteTitleForSeconds:self.pendingSelfDestructSeconds])
			: TGStr_Chat_SelfDestructTimerPlaceholder();
		addOption(timer, TGChatSendOptionSelfDestructTimer);
	}
	if ([self allowsMessageEffects])
		addOption(self.pendingEffectId && self.pendingEffectEmoji.length
						  ? TGStr_Chat_MessageEffect(self.pendingEffectEmoji)
						  : TGStr_Chat_MessageEffectPlaceholder(),
				  TGChatSendOptionMessageEffect);
	if (self.availableSenders.count > 1)
		addOption(TGStr_Conversation_SendMessageAs(), TGChatSendOptionSendAs);
	if (![TGContactsService isSecretChat:self.chatId])
		addOption(TGStr_Chat_TextTools(), TGChatSendOptionTextTools);
	if (hasText && self.directMessagesTopicId == 0 && ![TGContactsService isSecretChat:self.chatId]) {
		addOption(reminders ? TGStr_Conversation_SetReminder_Title() : TGStr_Conversation_SendMessage_ScheduleMessage(),
				  TGChatSendOptionSchedule);
		if (!self.group && !reminders && !self.chatIsWithBot)
			addOption(TGStr_Conversation_SendMessage_SendWhenOnline(), TGChatSendOptionWhenOnline);
	}
	if (self.scheduledMessages.count)
		addOption(reminders ? TGStr_ScheduledMessages_RemindersTitle() : TGStr_VoiceOver_ScheduledMessages(),
				  TGChatSendOptionScheduledMessages);

	if (!titles.count)
		return;

	NSMutableArray *items = [NSMutableArray array];
	for (NSString *title in titles)
		[items addObject:@{ @"title" : title }];

	CGRect anchor = [self.view convertRect:self.sendButton.bounds fromView:self.sendButton];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items
					atPoint:CGPointMake(CGRectGetMidX(anchor), CGRectGetMinY(anchor))
					 inView:self.view
				   onChoice:^(NSInteger index, NSString *title) {
					   [weakSelf anchorSheetToView:weakSelf.sendButton];
					   [weakSelf runSendOption:[options[index] integerValue]];
				   }];
}

- (void)runSendOption:(TGChatSendOption)option {
	switch (option) {
		case TGChatSendOptionSilently: {
			self.sendSilently = YES;
			[self sendTapped];
			self.sendSilently = NO;
			return;
		}
		case TGChatSendOptionWhenOnline: {
			self.scheduleWhenOnline = YES;
			[self sendTapped];
			return;
		}
		case TGChatSendOptionViewOnce: {
			self.sendMediaOnce = !self.sendMediaOnce;
			if (self.sendMediaOnce)
				self.pendingSelfDestructSeconds = 0;
			[TGSnackbar showInView:self.view
							  text:(self.sendMediaOnce
										   ? TGStr_Chat_TheNextPhotoOrVideoCan()
										   : TGStr_Chat_PhotosAndVideosStayInTheChat())
						   seconds:3
						  onCommit:nil];
			return;
		}
		case TGChatSendOptionSelfDestructTimer: {
			[self showSelfDestructTimerPicker];
			return;
		}
		case TGChatSendOptionMessageEffect: {
			[self showEffectPicker];
			return;
		}
		case TGChatSendOptionTextTools: {
			[self showTextTools];
			return;
		}
		case TGChatSendOptionSendAs: {
			[self showSendAsPicker];
			return;
		}
		case TGChatSendOptionSchedule: {
			[self showSchedulePicker];
			return;
		}
		case TGChatSendOptionScheduledMessages: {
			[self showScheduledMessages];
			return;
		}
	}
}

- (void)showSelfDestructTimerPicker {
	static const NSInteger kSelfDestructTimerLadder[] = { 3, 10, 30 };
	__weak typeof(self) weakSelf = self;
	void (^applySelfDestructSeconds)(NSInteger) = ^(NSInteger seconds) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.pendingSelfDestructSeconds = seconds;
		if (seconds > 0)
			strongSelf.sendMediaOnce = NO;
		[TGSnackbar showInView:strongSelf.view
						  text:(seconds > 0
									   ? TGStr_Chat_TheNextPhotoOrVideoWillSelfDestruct([TGAutoDelete autoDeleteTitleForSeconds:seconds])
									   : TGStr_Chat_PhotosAndVideosStayInTheChat())
					   seconds:3
					  onCommit:nil];
	};
	NSMutableArray *actions = [NSMutableArray array];
	for (NSUInteger i = 0; i < sizeof(kSelfDestructTimerLadder) / sizeof(kSelfDestructTimerLadder[0]); i++) {
		NSInteger seconds = kSelfDestructTimerLadder[i];
		TGActionSheetAction *action = [[TGActionSheetAction alloc]
			initWithTitle:[TGAutoDelete autoDeleteTitleForSeconds:seconds]
				   action:nil];
		action.handler = ^{
			applySelfDestructSeconds(seconds);
		};
		[actions addObject:action];
	}
	TGActionSheetAction *offAction = [[TGActionSheetAction alloc]
		initWithTitle:TGStr_MediaPicker_Timer_DoNotDelete()
			   action:nil];
	offAction.handler = ^{
		applySelfDestructSeconds(0);
	};
	[actions addObject:offAction];
	[actions addObject:[[TGActionSheetAction alloc]
		initWithTitle:TGStr_Common_Cancel()
			   action:nil
				 type:TGActionSheetActionTypeCancel]];

	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_Chat_SelfDestructTimerPlaceholder()
			  actions:actions
		  actionBlock:nil
			   target:nil];
	[sheet tg_showFromRect:self.sendButton.bounds inView:self.sendButton];
}

- (BOOL)isRemindersChat {
	return (self.chatId == [TGSettingsService savedMessagesChatId]);
}

- (BOOL)allowsViewOnceMedia {
	return !self.group && ![self isRemindersChat] &&
		![TGContactsService isSecretChat:self.chatId];
}

- (void)loadAvailableSenders {
	if (!self.group || !self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService availableMessageSendersForChat:self.chatId completion:^(NSArray *senders, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (strongSelf && !error && senders.count > 1)
			strongSelf.availableSenders = senders;
	}];
	[TGChatService currentSenderForChatId:self.chatId completion:^(int64_t senderId, BOOL isChat, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.currentSenderId = senderId;
		strongSelf.currentSenderIsChat = isChat;
		[strongSelf refreshSendAsPlaceholder];
	}];
}

- (void)chatMessageSenderChanged:(TGChatMessageSenderDidChangePayload *)payload {
	if (!self.group || !self.chatId)
		return;
	if (payload.chatId != self.chatId)
		return;
	self.currentSenderId = payload.senderId;
	self.currentSenderIsChat = payload.isChat;
	[self refreshSendAsPlaceholder];
}

- (void)refreshSendAsPlaceholder {
	if (!self.inputPlaceholder)
		return;
	NSString *name = self.currentSenderIsChat ? [self currentSenderName] : nil;
	self.inputPlaceholder.text = name.length
		? TGStr_Conversation_SendAsPlaceholder(name)
		: TGStr_Conversation_InputTextPlaceholder();
}

- (NSString *)currentSenderName {
	for (NSDictionary *sender in self.availableSenders)
		if ([sender[@"senderId"] longLongValue] == self.currentSenderId &&
			[sender[@"isChat"] boolValue] == self.currentSenderIsChat)
			return sender[@"name"];
	return nil;
}

- (void)showSendAsPicker {
	if (!self.group || !self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService availableMessageSendersForChat:self.chatId completion:^(NSArray *senders, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_Chat_CouldNotLoadSendAs() message:TGStr_Login_UnknownError()];
			return;
		}
		strongSelf.availableSenders = senders;
		if (senders.count < 2) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_SendAsUnavailable() message:TGStr_Chat_SendAsNoLongerAvailable()];
			return;
		}
		[strongSelf presentSendAsPickerForSenders:senders];
	}];
}

- (void)presentSendAsPickerForSenders:(NSArray *)senders {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	for (NSUInteger i = 0; i < senders.count; i++) {
		NSDictionary *sender = senders[i];
		BOOL current = [sender[@"senderId"] longLongValue] == self.currentSenderId &&
			[sender[@"isChat"] boolValue] == self.currentSenderIsChat;
		NSString *title = sender[@"name"];
		NSString *displayTitle = title;
		if (current)
			displayTitle = TGStr_Chat_Current(title);
		else if (TGSendAsSenderRequiresPremiumUpgrade(sender, [TGSettingsService isPremiumAccount]))
			displayTitle = TGStr_Chat_RequiresPremiumSuffix(title);
		NSInteger index = (NSInteger)i;
		[actions addObject:[TGActionSheetAction actionWithTitle:displayTitle handler:^{
			[weakSelf runSendAsPickerIndex:index];
		}]];
	}
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Conversation_SendMessageAs() actions:actions actionBlock:nil target:nil];
	[TGActionSheet presentRetainedSheet:sheet fromRect:self.sendButton.bounds inView:self.sendButton];
}

- (void)runSendAsPickerIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.availableSenders.count)
		return;
	NSDictionary *sender = self.availableSenders[index];
	int64_t senderId = [sender[@"senderId"] longLongValue];
	BOOL isChat = [sender[@"isChat"] boolValue];
	if (senderId == self.currentSenderId && isChat == self.currentSenderIsChat)
		return;
	if (TGSendAsSenderRequiresPremiumUpgrade(sender, [TGSettingsService isPremiumAccount])) {
		[self showAlertTitle:TGStr_Alert_Title_PremiumNeeded() message:nil];
		return;
	}
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGChatService setSendAsSenderId:senderId isChat:isChat forChatId:chatId completion:^(TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotChangeSender() message:nil];
			[TGChatService currentSenderForChatId:chatId completion:^(int64_t currentSenderId, BOOL currentIsChat, TDError *currentError) {
				TGChatViewController *innerSelf = weakSelf;
				if (!innerSelf || currentError)
					return;
				innerSelf.currentSenderId = currentSenderId;
				innerSelf.currentSenderIsChat = currentIsChat;
			}];
			return;
		}
		strongSelf.currentSenderId = senderId;
		strongSelf.currentSenderIsChat = isChat;
	}];
}

@end
