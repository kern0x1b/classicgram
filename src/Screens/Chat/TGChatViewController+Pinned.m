#import "TGClient+ChatManagement.h"
#import "TGTDLibErrorCodes.h"
#import "TGClient+Private.h"
#import "TGMessageService.h"
#import "TGMessageModel.h"
#import "TDError.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGEmoji.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGChatUpgradeMarkerFilter.h"

@implementation TGChatViewController (Pinned)

static NSString *TGPinnedBannerLoadingText(void) {
	return TGStr_Chat_PinnedListPreview_Loading();
}

static NSString *TGFirstLineOfText(NSString *text) {
	if (![text isKindOfClass:NSString.class] || !text.length)
		return @"";
	NSArray *lines = [text componentsSeparatedByCharactersInSet:
			[NSCharacterSet newlineCharacterSet]];
	NSCharacterSet *blank = [NSCharacterSet whitespaceAndNewlineCharacterSet];
	for (NSString *line in lines) {
		NSString *trimmed = [line stringByTrimmingCharactersInSet:blank];
		if (trimmed.length)
			return trimmed;
	}
	return @"";
}

static NSString *TGPhraseFromContentType(NSString *ctype) {
	NSString *rest = [ctype hasPrefix:@"message"] ? [ctype substringFromIndex:7] : ctype;
	if (!rest.length)
		return TGStr_Conversation_InputTextPlaceholder();
	NSMutableString *out = [NSMutableString stringWithCapacity:rest.length + 8];
	for (NSInteger i = 0; i < rest.length; i++) {
		unichar c = [rest characterAtIndex:i];
		if (i > 0 && c >= 'A' && c <= 'Z') {
			[out appendString:@" "];
			[out appendFormat:@"%C", (unichar)(c - 'A' + 'a')];
		} else {
			[out appendFormat:@"%C", c];
		}
	}
	return out;
}

- (void)loadPinnedMessage {
	__weak typeof(self) weakSelf = self;
	[TGMessageService pinnedMessagesWithChatId:self.chatId threadId:self.threadId savedTopicId:self.savedTopicId completion:^(TDFoundChatMessages *found, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		NSMutableArray<TGMessagePresentation *> *pinned = [NSMutableArray array];
		for (TDMessage *message in found.messages) {
			TGMessagePresentation *presentation = [TGMessageService presentationOfMessage:message];
			if (presentation)
				[pinned insertObject:presentation atIndex:0];
		}
		if (pinned.count || strongSelf.threadId != 0 || strongSelf.savedTopicId != 0) {
			[strongSelf adoptPinnedMessages:pinned];
			return;
		}
		[TGMessageService pinnedMessageForChat:strongSelf.chatId completion:^(TDMessage *message, TDError *innerError) {
			TGChatViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (innerError.code == TGTDLibErrorCodeNotFound) {
				[innerSelf adoptPinnedMessages:@[]];
				return;
			}
			if (innerError || !message)
				return;
			[innerSelf adoptPinnedMessages:@[ [TGMessageService presentationOfMessage:message] ]];
		}];
	}];
}

- (void)adoptPinnedMessages:(NSArray<TGMessagePresentation *> *)messages {
	int64_t previous = self.pinnedMessageId;
	self.pinnedMessages = messages;
	if (!self.pinnedMessages.count) {
		self.pinnedMessageId = 0;
		self.pinnedMessage = nil;
		self.pinnedIndex = 0;
		[self hidePinnedBanner];
		[self leavePinnedListIfShowing];
		return;
	}

	NSInteger keep = NSNotFound;
	for (NSInteger i = 0; i < (NSInteger)self.pinnedMessages.count; i++) {
		if (self.pinnedMessages[i].message.identifier == previous) {
			keep = i;
			break;
		}
	}
	self.pinnedIndex = (keep != NSNotFound)
		? keep
		: (NSInteger)self.pinnedMessages.count - 1;
	[self showPinnedMessageAtIndex:self.pinnedIndex];
	if (self.messagesBeforePinnedList)
		[self showAllPinnedMessages];
}

- (void)showPinnedMessageAtIndex:(NSInteger)index {
	if (!self.pinnedMessages.count)
		return;
	if (index < 0 || index >= (NSInteger)self.pinnedMessages.count)
		index = 0;
	self.pinnedIndex = index;

	TGMessagePresentation *m = self.pinnedMessages[index];
	self.pinnedMessage = m;
	self.pinnedMessageId = m.message.identifier;

	NSString *text = [self pinnedBannerBodyFor:m];
	NSString *caption = [self pinnedBannerCaption];

	UILabel *captionLabel = (UILabel *)[self.pinnedBanner viewWithTag:kPinnedBannerCaptionTag];
	UILabel *bodyLabel = (UILabel *)[self.pinnedBanner viewWithTag:kPinnedBannerBodyTag];
	if (captionLabel && bodyLabel) {
		captionLabel.text = caption;
		bodyLabel.text = text;
	} else {
		[self showPinnedBanner:text caption:caption];
	}

	if (![self pinnedMessageIsResolved:m])
		[self resolvePinnedMessageAtIndex:index];
}

- (NSString *)pinnedBannerBodyFor:(TGMessagePresentation *)m {
	if (!m.flat)
		return TGPinnedBannerLoadingText();

	NSString *kind = [m.kind isKindOfClass:NSString.class] ? m.kind : nil;
	NSString *text = TGFirstLineOfText(m.text);

	if ([kind isEqualToString:@"messageSticker"] ||
		[kind isEqualToString:@"messageAnimatedEmoji"])
		return text.length ? TGStr_Message_StickerText(text) : TGStr_Message_Sticker();

	if (text.length)
		return text;

	NSString *label = [self quoteKindLabelFor:m.flat];
	if (label.length)
		return label;
	if (kind.length)
		return TGPhraseFromContentType(kind);
	return TGPinnedBannerLoadingText();
}

- (BOOL)pinnedMessageIsResolved:(TGMessagePresentation *)m {
	if (!m.flat)
		return NO;
	if (m.text.length)
		return YES;
	return [m.kind isKindOfClass:NSString.class] && [m.kind length];
}

- (void)resolvePinnedMessageAtIndex:(NSInteger)index {
	int64_t messageId = self.pinnedMessageId;
	if (messageId == 0)
		return;

	__weak typeof(self) weakSelf = self;
	[TGMessageService messageWithChatId:self.chatId
								  messageId:messageId
						  completion:^(TDMessage *message, TDError *error) {
							  TGChatViewController *strongSelf = weakSelf;
							  TGMessagePresentation *presented = error ? nil : [TGMessageService presentationOfMessage:message];
							  if (!strongSelf || ![strongSelf pinnedMessageIsResolved:presented])
								  return;
							  if (index < 0 || index >= (NSInteger)strongSelf.pinnedMessages.count)
								  return;
							  if (strongSelf.pinnedMessages[index].message.identifier != messageId)
								  return;

							  NSMutableArray *merged = [strongSelf.pinnedMessages mutableCopy];
							  [merged replaceObjectAtIndex:index withObject:presented];
							  strongSelf.pinnedMessages = merged;
							  if (strongSelf.pinnedIndex == index)
								  [strongSelf showPinnedMessageAtIndex:index];
						  }];
}

- (NSString *)pinnedBannerCaption {
	NSInteger total = (NSInteger)self.pinnedMessages.count;
	if (total < 2)
		return TGStr_Conversation_PinnedMessage();
	return [NSString stringWithFormat:@"%@ #%ld", TGStr_Conversation_PinnedMessage(),
		(long)(self.pinnedIndex + 1)];
}

- (void)hidePinnedBanner {
	if (!self.pinnedBanner)
		return;
	[self.pinnedBanner removeFromSuperview];
	self.pinnedBanner = nil;
	UIEdgeInsets insets = self.table.contentInset;
	insets.top -= self.pinnedBannerInset;
	self.pinnedBannerInset = 0;
	self.table.contentInset = insets;
	self.table.scrollIndicatorInsets = insets;
	[self centreEmptyPlate];
	[self updateShortContentInset];
}

- (void)showPinnedBanner:(NSString *)text {
	[self showPinnedBanner:text caption:TGStr_Conversation_PinnedMessage()];
}

- (void)paintBannerGround:(UIView *)view {
	view.backgroundColor = [[TGTheme shared] inputBarColour];
	UIImage *strip = [UIImage imageNamed:@"ConversationInputPanel_Background"];
	if (strip == nil)
		return;
	UIImageView *ground = [[UIImageView alloc] initWithFrame:view.bounds];
	ground.image = [strip stretchableImageWithLeftCapWidth:0 topCapHeight:0];
	ground.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleHeight;
	ground.userInteractionEnabled = NO;
	[view addSubview:ground];
}

- (void)showPinnedBanner:(NSString *)text caption:(NSString *)captionText {
	[self hidePinnedBanner];
	CGRect b = self.view.bounds;
	const CGFloat height = 39;
	UIControl *banner = [[UIControl alloc] initWithFrame:
			CGRectMake(0, 0, b.size.width, height)];
	[self paintBannerGround:banner];
	banner.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[banner addTarget:self action:@selector(pinnedBannerTapped)
		forControlEvents:UIControlEventTouchUpInside];
	[banner addTarget:self action:@selector(pinnedBannerPressed:)
		forControlEvents:UIControlEventTouchDown];
	[banner addTarget:self action:@selector(pinnedBannerReleased:)
		forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside |
		UIControlEventTouchCancel];
	[banner addGestureRecognizer:[[UILongPressGestureRecognizer alloc]
									 initWithTarget:self
											 action:@selector(pinnedBannerHeld:)]];

	const CGFloat textLeft = 12;
	const CGFloat closeWidth = 32;
	const CGFloat textRight = closeWidth + 4;
	UILabel *caption = [[TGEmojiLabel alloc] initWithFrame:
			CGRectMake(textLeft, 3, b.size.width - textLeft - textRight, 16)];
	caption.text = captionText.length ? captionText : TGStr_Conversation_PinnedMessage();
	caption.font = [UIFont boldSystemFontOfSize:13];
	caption.textColor = [UIColor colorWithRed:0.302f green:0.408f blue:0.549f alpha:1.0f];
	caption.backgroundColor = [UIColor clearColor];
	caption.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	caption.tag = kPinnedBannerCaptionTag;
	[banner addSubview:caption];

	UILabel *body = [[TGEmojiLabel alloc] initWithFrame:
			CGRectMake(textLeft, 19, b.size.width - textLeft - textRight, 17)];
	body.text = text;
	body.font = [UIFont systemFontOfSize:13];
	body.textColor = [UIColor colorWithWhite:0.533f alpha:1.0f];
	body.backgroundColor = [UIColor clearColor];
	body.numberOfLines = 1;
	body.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	body.tag = kPinnedBannerBodyTag;
	[banner addSubview:body];

	UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
	close.frame = CGRectMake(b.size.width - closeWidth, 0, closeWidth, height - 1);
	close.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
	[close setTitle:TGStr_Chat_ComposeBannerClose() forState:UIControlStateNormal];
	[close setTitleColor:[UIColor colorWithWhite:0.533f alpha:1.0f]
				 forState:UIControlStateNormal];
	[close setTitleColor:[[TGTheme shared] accentColour]
				 forState:UIControlStateHighlighted];
	close.titleLabel.font = [UIFont systemFontOfSize:20];
	[close addTarget:self action:@selector(pinnedBannerCloseTapped)
		forControlEvents:UIControlEventTouchUpInside];
	[banner addSubview:close];

	UIView *hair = [[UIView alloc] initWithFrame:
			CGRectMake(0, height - 1, b.size.width, 1)];
	hair.backgroundColor = [UIColor colorWithRed:0.835f green:0.871f blue:0.898f alpha:1.0f];
	hair.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[banner addSubview:hair];

	UIView *litPlate = [[UIView alloc] initWithFrame:
			CGRectMake(0, 0, b.size.width, height - 1)];
	litPlate.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.08f];
	litPlate.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	litPlate.userInteractionEnabled = NO;
	litPlate.alpha = 0.0f;
	litPlate.tag = kPinnedBannerHighlightTag;
	[banner addSubview:litPlate];

	[self.view addSubview:banner];
	self.pinnedBanner = banner;
	self.pinnedBannerInset = height;

	UIEdgeInsets insets = self.table.contentInset;
	insets.top += height;
	self.table.contentInset = insets;
	self.table.scrollIndicatorInsets = insets;
	[self centreEmptyPlate];
	[self updateShortContentInset];
}

- (void)pinnedBannerPressed:(UIControl *)banner {
	[banner viewWithTag:kPinnedBannerHighlightTag].alpha = 1.0f;
}

- (void)pinnedBannerReleased:(UIControl *)banner {
	UIView *lit = [banner viewWithTag:kPinnedBannerHighlightTag];
	[UIView animateWithDuration:0.2 delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{ lit.alpha = 0.0f; }
					 completion:nil];
}

- (void)pinnedBannerTapped {
	if (self.messagesBeforePinnedList)
		return;
	if (self.pinnedMessageId == 0)
		return;

	TGMessagePresentation *target = self.pinnedMessage;
	int64_t targetId = self.pinnedMessageId;
	[self advancePinnedBanner];
	[self jumpToPinnedMessage:target withId:targetId];
}

- (void)pinnedBannerCloseTapped {
	if (self.pinnedMessageId == 0)
		return;

	int64_t chatId = self.chatId;
	int64_t messageId = self.pinnedMessageId;

	[self purgeDeletedPinnedMessageId:messageId];

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.view
					   text:TGStr_Chat_MessageUnpinned()
					seconds:5
					   kind:TGSnackbarKindDestructiveUndo
				   onCommit:^{
					   [TGMessageService unpinChatMessageWithChatId:chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *error) {
												 TGChatViewController *strongSelf = weakSelf;
												 if (!strongSelf || !error)
													 return;
												 [TGSnackbar showInView:strongSelf.view
																   text:TGStr_Toast_CouldNotUnpinMessage()
																seconds:2
															   onCommit:nil];
											 }];
				   }];

	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [weakSelf loadPinnedMessage]; });
}

- (void)jumpToPinnedMessage:(TGMessagePresentation *)message withId:(int64_t)messageId {
	(void)message;
	__weak typeof(self) weakSelf = self;
	[self jumpToMessageId:messageId inCurrentChatNotFound:^{
		[weakSelf purgeDeletedPinnedMessageId:messageId];
	}];
}

- (void)jumpToMessageId:(int64_t)messageId inCurrentChatNotFound:(void (^)(void))notFound {
	if (messageId == 0 || [self scrollToMessageId:messageId])
		return;

	__weak typeof(self) weakSelf = self;
	[TGMessageService messageWithChatId:self.chatId
							  messageId:messageId
							 completion:^(TDMessage *fetched, TDError *error) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf)
									 return;
								 if (error != nil && error.code == TGTDLibErrorCodeNotFound) {
									 if (notFound)
										 notFound();
									 return;
								 }
								 if (error != nil || fetched == nil) {
									 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotJumpToMessage()];
									 return;
								 }
								 if ([strongSelf scrollToMessageId:messageId])
									 return;
								 if ([strongSelf insertMessagePlaceholder:[TGMessageService presentationOfMessage:fetched]]) {
								   [strongSelf.table reloadData];
								   if ([strongSelf scrollToMessageId:messageId])
									   return;
							   }
							   [strongSelf loadDeeperHistoryAndScrollTo:messageId];
						   }];
}

- (void)advancePinnedBanner {
	if (self.pinnedMessages.count < 2)
		return;
	NSInteger next = self.pinnedIndex - 1;
	if (next < 0)
		next = (NSInteger)self.pinnedMessages.count - 1;
	[self showPinnedMessageAtIndex:next];
}

- (void)showAllPinnedMessages {
	if (!self.pinnedMessages.count)
		return;
	if (!self.messagesBeforePinnedList) {
		self.messagesBeforePinnedList = self.messages;
		self.rightItemBeforePinnedList = self.navigationItem.rightBarButtonItem;
		self.titleViewBeforePinnedList = self.navigationItem.titleView;
		self.navigationItem.titleView = nil;
		self.navigationItem.rightBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Done() bold:YES
									   target:self
									   action:@selector(leavePinnedList)];
	}
	[self hidePinnedBanner];
	self.messages = self.pinnedMessages;
	self.anchorToBottom = NO;
	[self.table reloadData];
	[self updateEmptyState];
	[self setPinnedListTitle];
}

- (void)setPinnedListTitle {
	NSInteger total = (NSInteger)self.pinnedMessages.count;
	self.navigationItem.title = TGStr_Conversation_PinnedMessagesCount(total);
}

- (void)leavePinnedList {
	if (!self.messagesBeforePinnedList)
		return;
	self.messages = self.messagesBeforePinnedList;
	self.messagesBeforePinnedList = nil;
	self.navigationItem.rightBarButtonItem = self.rightItemBeforePinnedList;
	self.rightItemBeforePinnedList = nil;
	self.navigationItem.title = nil;
	if (self.titleViewBeforePinnedList) {
		self.navigationItem.titleView = self.titleViewBeforePinnedList;
		self.titleViewBeforePinnedList = nil;
	}
	[self.table reloadData];
	[self updateEmptyState];
	[self scrollToBottomAnimated:NO];
	if (self.pinnedMessages.count)
		[self showPinnedMessageAtIndex:self.pinnedIndex];
}

- (void)purgeDeletedPinnedMessageId:(int64_t)messageId {
	if (messageId == 0 || !self.pinnedMessages.count)
		return;

	BOOL affected = self.pinnedMessageId == messageId;
	NSMutableArray *filtered = [NSMutableArray arrayWithCapacity:self.pinnedMessages.count];
	for (TGMessagePresentation *m in self.pinnedMessages) {
		if (m.message.identifier == messageId)
			affected = YES;
		else
			[filtered addObject:m];
	}
	if (!affected)
		return;
	[self adoptPinnedMessages:filtered];
}

- (void)refreshEditedPinnedMessage:(TGMessagePresentation *)message {
	if (!message.flat || !self.pinnedMessages.count)
		return;

	int64_t messageId = message.message.identifier;
	if (messageId == 0)
		return;

	NSInteger index = NSNotFound;
	for (NSInteger i = 0; i < (NSInteger)self.pinnedMessages.count; i++) {
		if (self.pinnedMessages[i].message.identifier == messageId) {
			index = i;
			break;
		}
	}
	if (index == NSNotFound)
		return;

	NSMutableArray *updated = [self.pinnedMessages mutableCopy];
	[updated replaceObjectAtIndex:index withObject:message];
	self.pinnedMessages = updated;
	if (self.pinnedIndex == index)
		[self showPinnedMessageAtIndex:index];
}

- (BOOL)isMessagePinnedLocally:(int64_t)messageId {
	if (messageId == 0)
		return NO;
	for (TGMessagePresentation *m in self.pinnedMessages)
		if (m.message.identifier == messageId)
			return YES;
	return self.pinnedMessageId == messageId;
}

- (void)leavePinnedListIfShowing {
	if (self.messagesBeforePinnedList)
		[self leavePinnedList];
}

- (BOOL)insertMessagePlaceholder:(TGMessagePresentation *)message {
	int64_t messageId = message.message.identifier;
	if (messageId == 0 || [self rowForMessageId:messageId] != NSNotFound)
		return NO;

	NSMutableArray<TGMessagePresentation *> *merged = [self.messages mutableCopy] ?: [NSMutableArray array];
	NSInteger index = 0;
	while (index < (NSInteger)merged.count &&
		merged[index].message.identifier < messageId)
		index++;
	[merged insertObject:message atIndex:index];
	self.messages = merged;
	self.anchorToBottom = NO;
	return YES;
}

- (void)loadDeeperHistoryAndScrollTo:(int64_t)messageId {
	if (self.deeperHistoryPending)
		return;
	self.deeperHistoryPending = YES;

	__weak typeof(self) weakSelf = self;
	void (^applyDeeper)(NSArray *) = ^(NSArray *messages) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.deeperHistoryPending = NO;
		if (messages.count > strongSelf.messages.count) {
			strongSelf.messages = [strongSelf messagesMerging:messages];
			strongSelf.anchorToBottom = NO;
			[strongSelf.table reloadData];
			[strongSelf fetchMissingImages];
			[strongSelf resolveUnknownSenders];
			[strongSelf resolveUnknownForwardOrigins];
			[strongSelf fetchMissingQuotes];
		}
		[strongSelf scrollToMessageId:messageId];
	};

	if (self.savedTopicId != 0) {
		[TGMessageService historyForSavedTopic:self.savedTopicId
							   limit:400
						  completion:applyDeeper];
		return;
	}

	if (self.directMessagesTopicId != 0) {
		[TGMessageService historyForDirectMessagesTopic:self.directMessagesTopicId
									   inChat:self.chatId
										limit:400
								   completion:applyDeeper];
		return;
	}

	[TGMessageService historyForChat:self.chatId
					thread:self.threadId
					 limit:400
				completion:applyDeeper];
}

- (NSArray *)messagesMerging:(NSArray *)incoming {
	NSMutableDictionary *byId = [NSMutableDictionary dictionary];
	NSMutableArray *unkeyed = [NSMutableArray array];
	NSMutableArray *sources = [NSMutableArray array];
	if (self.messages)
		[sources addObject:self.messages];
	NSArray *upgraded = TGMessagesWithChatUpgradeMarkersRemoved(incoming);
	if (upgraded)
		[sources addObject:upgraded];
	for (NSArray *source in sources) {
		for (TGMessagePresentation *m in source) {
			if (m.message.identifier != 0)
				byId[@(m.message.identifier)] = m;
			else
				[unkeyed addObject:m];
		}
	}
	NSArray *keys = [[byId allKeys] sortedArrayUsingComparator:^NSComparisonResult(NSNumber *a, NSNumber *b) {
		int64_t left = a.longLongValue, right = b.longLongValue;
		if (left == right)
			return NSOrderedSame;
		return left < right ? NSOrderedAscending : NSOrderedDescending;
	}];
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:byId.count + unkeyed.count];
	for (NSNumber *key in keys)
		[out addObject:byId[key]];
	[out addObjectsFromArray:unkeyed];
	return out;
}

- (void)pinnedBannerHeld:(UILongPressGestureRecognizer *)hold {
	if (hold.state != UIGestureRecognizerStateBegan)
		return;
	[self showPinnedBannerMenu];
}

- (void)showPinnedBannerMenu {
	if (self.pinnedMessageId == 0)
		return;

	int64_t chatId = self.chatId;
	int64_t messageId = self.pinnedMessageId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService messagePropertiesWithChatId:chatId
										messageId:messageId
									   completion:^(TDMessageProperties *properties, TDError *error) {
										   TGChatViewController *strongSelf = weakSelf;
										   if (!strongSelf || !strongSelf.pinnedBanner)
											   return;
										   [strongSelf presentPinnedBannerMenuCanUnpinAll:error == nil && properties.canBePinned];
									   }];
}

- (void)presentPinnedBannerMenuCanUnpinAll:(BOOL)canUnpinAll {
	TGActionSheet *sheetAlloc = [TGActionSheet alloc];
	UIActionSheet *sheet = canUnpinAll
		? [sheetAlloc initWithTitle:TGStr_Channel_AdminLogFilter_EventsPinned()
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
			  destructiveButtonTitle:TGStr_Chat_PanelUnpinAllMessages()
				   otherButtonTitles:TGStr_Chat_PinnedListPreview_ShowAllMessages(), nil]
		: [sheetAlloc initWithTitle:TGStr_Channel_AdminLogFilter_EventsPinned()
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
			  destructiveButtonTitle:nil
				   otherButtonTitles:TGStr_Chat_PinnedListPreview_ShowAllMessages(), nil];
	sheet.tag = kPinnedSheetTag;
	[sheet tg_showFromRect:self.pinnedBanner.bounds inView:self.pinnedBanner];
}

- (void)unpinEverything {
	int64_t chatId = self.chatId;
	int64_t threadId = self.threadId;
	int64_t savedTopicId = self.savedTopicId;

	self.pinnedMessageId = 0;
	self.pinnedMessages = @[];
	self.pinnedIndex = 0;
	[self leavePinnedListIfShowing];
	[self hidePinnedBanner];

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.view
					   text:TGStr_Topics_PinnedMessagesRemoved()
					seconds:5
					   kind:TGSnackbarKindDestructiveUndo
				   onCommit:^{
					   void (^afterUnpin)(TDError *) = ^(TDError *error) {
						   TGChatViewController *strongSelf = weakSelf;
						   if (!strongSelf || !error)
							   return;
						   [TGSnackbar showInView:strongSelf.view
											 text:TGStr_Chat_CouldNotUnpinAllMessages()
										  seconds:2
										 onCommit:nil];
					   };
					   if (threadId != 0) {
						   [TGMessageService unpinAllForumTopicMessagesWithChatId:chatId
																		   forumTopicId:(int32_t)threadId
																	  completion:^(__unused TDOk *ok, TDError *error) { afterUnpin(error); }];
						   return;
					   }
					   if (savedTopicId != 0) {
						   [TGMessageService unpinAllMessagesInSavedTopicWithTopicId:savedTopicId
																 completion:afterUnpin];
						   return;
					   }
					   [TGMessageService unpinAllChatMessagesWithChatId:chatId completion:^(__unused TDOk *ok, TDError *error) { afterUnpin(error); }];
				   }];

	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [weakSelf loadPinnedMessage]; });
}

@end
