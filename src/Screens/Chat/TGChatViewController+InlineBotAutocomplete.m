#import "TGChatViewController.h"
#import "TDError.h"
#import "TGBotService.h"
#import "TGContactsService.h"
#import "TGFriendlyError.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Bots.h"
#import "TGClient+Contacts.h"
#import "TGClient+DirectMessages.h"
#import "TGStickerCatalogService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInlineQueryResultsViewController.h"
#import "TGTheme.h"
#import "TGInlineResultItem.h"
#import "TGMentionTrigger.h"
#import "TGMessageService.h"

static const NSTimeInterval kInlineBotQueryDebounce = 0.35;

@implementation TGChatViewController (InlineBotAutocomplete)

- (int64_t)cachedInlineBotIdForUsername:(NSString *)username {
	if (!username.length)
		return 0;
	for (NSDictionary *bot in self.recentInlineBotList) {
		NSString *botUsername = bot[@"username"];
		if ([botUsername isKindOfClass:NSString.class] &&
			[botUsername caseInsensitiveCompare:username] == NSOrderedSame)
			return [bot[@"id"] longLongValue];
	}
	return 0;
}

- (BOOL)updateInlineBotQueryTrigger {
	NSString *text = self.input.text;
	NSRange usernameRange = TGInlineBotUsernameRangeInText(text);
	if (usernameRange.location == NSNotFound) {
		[self clearInlineBotQuery];
		return NO;
	}

	NSString *username = [text substringWithRange:usernameRange];
	NSRange caret = self.input.selectedRange;
	NSRange queryRange = TGInlineBotQueryRangeInText(text, caret.location);
	int64_t botId = [self cachedInlineBotIdForUsername:username];

	if (!botId) {
		[self clearInlineBotQuery];
		if (queryRange.location != NSNotFound)
			[self resolveInlineBotUsername:username];
		return NO;
	}

	if (queryRange.location == NSNotFound) {
		[self clearInlineBotQuery];
		return NO;
	}

	[self clearMentionSuggestions];

	NSString *query = [text substringWithRange:queryRange];
	if ([self.inlineQueryActiveUsername isEqualToString:username] &&
		[self.inlineQueryActiveQuery isEqualToString:query])
		return YES;

	self.inlineQueryActiveUsername = username;
	self.inlineQueryActiveQuery = query;
	self.inlineQueryBotId = botId;
	[self scheduleInlineQueryForBot:botId query:query];
	return YES;
}

- (void)resolveInlineBotUsername:(NSString *)username {
	if (!username.length)
		return;
	NSString *key = username.lowercaseString;
	if (!self.inlineQueryUnresolvedUsernames)
		self.inlineQueryUnresolvedUsernames = [NSMutableSet set];
	if ([self.inlineQueryUnresolvedUsernames containsObject:key])
		return;
	if ([self.inlineQueryResolvingUsername isEqualToString:username])
		return;

	self.inlineQueryResolvingUsername = username;
	__weak typeof(self) weakSelf = self;
	[TGContactsService userIdForUsername:username completion:^(int64_t userId, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!userId) {
			if ([strongSelf.inlineQueryResolvingUsername isEqualToString:username])
				strongSelf.inlineQueryResolvingUsername = nil;
			[strongSelf.inlineQueryUnresolvedUsernames addObject:key];
			return;
		}

		[TGContactsService businessBotEligibilityForUserId:userId
												  completion:^(BOOL isBot, BOOL canConnectToBusiness, TDError *error) {
			TGChatViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if ([innerSelf.inlineQueryResolvingUsername isEqualToString:username])
				innerSelf.inlineQueryResolvingUsername = nil;
			if (!isBot) {
				[innerSelf.inlineQueryUnresolvedUsernames addObject:key];
				return;
			}

			NSArray *recent = innerSelf.recentInlineBotList;
			NSMutableArray *cache = recent ? [recent mutableCopy] : [NSMutableArray array];
			[cache addObject:@{ @"id" : @(userId), @"username" : username }];
			innerSelf.recentInlineBotList = cache;

			[innerSelf updateMentionSuggestions];
		}];
	}];
}

- (void)scheduleInlineQueryForBot:(int64_t)botId query:(NSString *)query {
	NSInteger generation = ++self.inlineQueryGeneration;
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kInlineBotQueryDebounce * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || generation != strongSelf.inlineQueryGeneration)
				return;
			[strongSelf runInlineQueryForBot:botId query:query offset:@""];
		});
}

- (void)showInlineQueryResults:(NSArray *)results buttonText:(NSString *)buttonText {
	if (!results.count && !buttonText.length) {
		[self clearInlineBotQuery];
		return;
	}
	if (!self.inlineQueryStrip) {
		if (!self.inputBar)
			return;
		[self buildInlineQueryStrip];
	}
	NSUInteger rowCount = results.count + (buttonText.length ? 1 : 0);
	CGFloat height = [self.inlineQueryStrip heightForResultCount:rowCount];
	CGRect frame = self.inlineQueryStrip.view.frame;
	frame.size.height = height;
	self.inlineQueryStrip.view.frame = frame;
	[self updateInlineQueryStripRule];
	[self.inlineQueryStrip setButtonText:buttonText];
	[self.inlineQueryStrip showResults:results];
	[self layoutChatStackAnimated:NO duration:0 curve:UIViewAnimationCurveEaseInOut];
}

- (void)appendInlineQueryResults:(NSArray *)results {
	if (!self.inlineQueryStrip)
		return;
	[self.inlineQueryStrip appendResults:results];
}

- (void)loadMoreInlineQueryResults {
	if (self.inlineQueryLoadingMore)
		return;
	NSString *nextOffset = self.inlineQueryNextOffset;
	int64_t botId = self.inlineQueryBotId;
	if (!nextOffset.length || !botId)
		return;
	[self runInlineQueryForBot:botId query:self.inlineQueryActiveQuery offset:nextOffset];
}

- (void)buildInlineQueryStrip {
	CGRect b = self.view.bounds;
	TGInlineQueryResultsViewController *strip = [[TGInlineQueryResultsViewController alloc] init];
	CGFloat height = [strip heightForResultCount:1];
	[self addChildViewController:strip];
	strip.view.frame = CGRectMake(0, CGRectGetMinY(self.inputBar.frame) - height,
		b.size.width, height);
	strip.view.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleTopMargin;
	strip.view.hidden = YES;
	[self.view addSubview:strip.view];
	[strip didMoveToParentViewController:self];

	UIView *rule = [[UIView alloc] initWithFrame:CGRectZero];
	rule.backgroundColor = [[TGTheme shared] separatorColour];
	rule.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleTopMargin;
	rule.hidden = YES;
	[self.view addSubview:rule];
	self.inlineQueryStripRule = rule;
	self.inlineQueryStrip = strip;

	__weak typeof(self) weakSelf = self;
	strip.onResultPicked = ^(TGInlineResultItem *result) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf sendInlineQueryResult:result];
	};
	strip.onVisibilityChanged = ^(__unused BOOL visible) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf updateInlineQueryStripRule];
		[strongSelf layoutChatStackAnimated:NO duration:0 curve:UIViewAnimationCurveEaseInOut];
	};
	strip.onButtonPicked = ^{
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.inlineQueryBotId)
			return;
		[TGBotService startBotWithBotUserId:strongSelf.inlineQueryBotId
							  chatId:strongSelf.chatId
						   parameter:(strongSelf.inlineQueryButtonParameter ?: @"")
						  completion:^(TDMessage *message, TDError *error) {
							  TGChatViewController *innerSelf = weakSelf;
							  if (!innerSelf || !error)
								  return;
							  [innerSelf showAlertTitle:@"" message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
						  }];
		[strongSelf clearInlineBotQuery];
	};
	strip.onNeedsMoreResults = ^{
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf loadMoreInlineQueryResults];
	};
}

- (void)updateInlineQueryStripRule {
	UIView *view = self.inlineQueryStrip.view;
	CGFloat pixel = 1.0f / [UIScreen mainScreen].scale;
	self.inlineQueryStripRule.frame = CGRectMake(view.frame.origin.x, view.frame.origin.y - pixel,
		view.frame.size.width, pixel);
	self.inlineQueryStripRule.hidden = view.hidden;
	[self.view bringSubviewToFront:self.inlineQueryStripRule];
}

- (void)sendInlineQueryResult:(TGInlineResultItem *)result {
	if (result.kind == TDInlineQueryResultKindInlineQueryResultAnimation) {
		long long fileId = result.fileId.longLongValue;
		if (fileId != 0) {
			__weak typeof(self) weakSelf = self;
			[TGStickerCatalogService saveGifWithFileId:fileId completion:^(TDError *error) {
				TGChatViewController *strongSelf = weakSelf;
				if (strongSelf && error != nil)
					[strongSelf showAlertTitle:@"" message:TGStr_GifPicker_ThisGIFIsHostedOutsideTelegram()];
			}];
		}
	}
	[TGMessageService sendInlineResult:result.identifier
								queryId:self.inlineQueryId
								 toChat:self.chatId
								 thread:self.threadId
					directMessagesTopic:self.directMessagesTopicId
							 savedTopic:self.savedTopicId
								replyTo:self.replyToId
								hideVia:NO];
	[self clearComposeState];
	self.input.text = @"";
	[self inputChanged];
	[self clearInlineBotQuery];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [weakSelf reload]; });
}

- (void)clearInlineBotQuery {
	self.inlineQueryGeneration++;
	self.inlineQueryActiveUsername = nil;
	self.inlineQueryActiveQuery = nil;
	self.inlineQueryBotId = 0;
	self.inlineQueryNextOffset = nil;
	self.inlineQueryButtonParameter = nil;
	self.inlineQueryLoadingMore = NO;
	if (self.inlineQueryStrip)
		[self.inlineQueryStrip clear];
}

@end
