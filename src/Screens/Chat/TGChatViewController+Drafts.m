#import "TGChatViewController.h"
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
	if (hasText)
		[titles addObject:TGStr_Conversation_SendMessage_SendSilently()];
	if ([self allowsViewOnceMedia]) {
		NSString *viewOnce = self.sendMediaOnce ? TGStr_Chat_KeepMediaInTheChat()
												: TGStr_MediaPicker_Timer_ViewOnce();
		[titles addObject:viewOnce];
		NSString *timer = self.pendingSelfDestructSeconds > 0
			? TGStr_Chat_SelfDestructTimer([TGClient autoDeleteTitleForSeconds:self.pendingSelfDestructSeconds])
			: TGStr_Chat_SelfDestructTimerPlaceholder();
		[titles addObject:timer];
	}
	if ([self allowsMessageEffects])
		[titles addObject:(self.pendingEffectId && self.pendingEffectEmoji.length
								  ? TGStr_Chat_MessageEffect(self.pendingEffectEmoji)
								  : TGStr_Chat_MessageEffectPlaceholder())];
	if (self.availableSenders.count > 1)
		[titles addObject:TGStr_Conversation_SendMessageAs()];
	if (![TGContactsService isSecretChat:self.chatId])
		[titles addObject:TGStr_Chat_TextTools()];
	if (hasText && self.directMessagesTopicId == 0 && ![TGContactsService isSecretChat:self.chatId]) {
		[titles addObject:(reminders ? TGStr_Conversation_SetReminder_Title() : TGStr_Conversation_SendMessage_ScheduleMessage())];
		if (!self.group && !reminders && !self.chatIsWithBot)
			[titles addObject:TGStr_Conversation_SendMessage_SendWhenOnline()];
	}
	if (self.scheduledMessages.count)
		[titles addObject:(reminders ? TGStr_ScheduledMessages_RemindersTitle() : TGStr_VoiceOver_ScheduledMessages())];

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
					   [weakSelf runSendOption:title];
				   }];
}

- (void)runSendOption:(NSString *)title {
	if ([title isEqualToString:TGStr_Conversation_SendMessage_SendSilently()]) {
		self.sendSilently = YES;
		[self sendTapped];
		self.sendSilently = NO;
		return;
	}
	if ([title isEqualToString:TGStr_Conversation_SendMessage_SendWhenOnline()]) {
		self.scheduleWhenOnline = YES;
		[self sendTapped];
		return;
	}
	if ([title isEqualToString:TGStr_MediaPicker_Timer_ViewOnce()] ||
		[title isEqualToString:TGStr_Chat_KeepMediaInTheChat()]) {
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
	if ([title hasPrefix:TGStr_Chat_SelfDestructTimerPlaceholder()]) {
		[self showSelfDestructTimerPicker];
		return;
	}
	if ([title isEqualToString:TGStr_Chat_TextTools()]) {
		[self showTextTools];
		return;
	}
	if ([title hasPrefix:TGStr_Chat_MessageEffectPlaceholder()]) {
		[self showEffectPicker];
		return;
	}
	if ([title isEqualToString:TGStr_Conversation_SendMessageAs()]) {
		[self showSendAsPicker];
		return;
	}
	if ([title isEqualToString:TGStr_Conversation_SendMessage_ScheduleMessage()] ||
		[title isEqualToString:TGStr_Conversation_SetReminder_Title()]) {
		[self showSchedulePicker];
		return;
	}
	if ([title isEqualToString:TGStr_VoiceOver_ScheduledMessages()] ||
		[title isEqualToString:TGStr_ScheduledMessages_RemindersTitle()])
		[self showScheduledMessages];
}

- (void)showSelfDestructTimerPicker {
	static const NSInteger kSelfDestructTimerLadder[] = { 3, 10, 30 };
	NSMutableArray *actions = [NSMutableArray array];
	for (NSUInteger i = 0; i < sizeof(kSelfDestructTimerLadder) / sizeof(kSelfDestructTimerLadder[0]); i++) {
		NSInteger seconds = kSelfDestructTimerLadder[i];
		[actions addObject:[[TGActionSheetAction alloc]
			initWithTitle:[TGClient autoDeleteTitleForSeconds:seconds]
				   action:[NSString stringWithFormat:@"%ld", (long)seconds]]];
	}
	[actions addObject:[[TGActionSheetAction alloc]
		initWithTitle:TGStr_MediaPicker_Timer_DoNotDelete()
			   action:@"off"]];
	[actions addObject:[[TGActionSheetAction alloc]
		initWithTitle:TGStr_Common_Cancel()
			   action:@"cancel"
				 type:TGActionSheetActionTypeCancel]];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_Chat_SelfDestructTimerPlaceholder()
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGChatViewController *strongSelf = weakSelf;
			  if (!strongSelf || [action isEqualToString:@"cancel"])
				  return;
			  NSInteger seconds = [action isEqualToString:@"off"] ? 0 : [action integerValue];
			  strongSelf.pendingSelfDestructSeconds = seconds;
			  if (seconds > 0)
				  strongSelf.sendMediaOnce = NO;
			  [TGSnackbar showInView:strongSelf.view
								text:(seconds > 0
											 ? TGStr_Chat_TheNextPhotoOrVideoWillSelfDestruct([TGClient autoDeleteTitleForSeconds:seconds])
											 : TGStr_Chat_PhotosAndVideosStayInTheChat())
							 seconds:3
							onCommit:nil];
		  }
			   target:self];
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
	[TGMessageService availableMessageSendersForChat:self.chatId completion:^(NSArray *senders, TDError *error) {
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
	[TGMessageService availableMessageSendersForChat:self.chatId completion:^(NSArray *senders, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Login_UnknownError()
						   seconds:2
						  onCommit:nil];
			return;
		}
		strongSelf.availableSenders = senders;
		if (senders.count < 2) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Chat_SendAsNoLongerAvailable()
						   seconds:2
						  onCommit:nil];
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
		[self showAlertTitle:@""
					  message:TGStr_Chat_SendAsNeedsPremium()];
		return;
	}
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGChatService setSendAsSenderId:senderId isChat:isChat forChatId:chatId completion:^(TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Chat_CouldNotChangeSender()
						   seconds:2
						  onCommit:nil];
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
