#import "TGStarsDataSource.h"
#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGStarsRowData.h"
#import "TGStarsScreen.h"
#import "TGTableRow.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGHexColour.h"
#import "TGPlainEmojiText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static const NSInteger kStarsItemRowHeight = 51;
static const NSInteger kStarsLineRowHeight = 44;

@interface TGStarsDataSource ()

- (TGTableRow *)statusRowWithIdentifier:(NSString *)identifier text:(NSString *)text;
- (TGTableRow *)moreRowWithIdentifier:(NSString *)identifier loading:(BOOL)loading action:(dispatch_block_t)action;
- (TGTableRow *)transactionRowWithTransaction:(NSDictionary *)transaction
										index:(NSUInteger)index
								   controller:(TGStarsViewController *)controller
									   action:(dispatch_block_t)action;
- (TGTableRow *)giftRowWithGift:(NSDictionary *)gift
						  index:(NSUInteger)index
					 controller:(TGStarsViewController *)controller
						 action:(dispatch_block_t)action;
- (TGTableRow *)subscriptionRowWithSubscription:(NSDictionary *)subscription
										  index:(NSUInteger)index
									 controller:(TGStarsViewController *)controller
										 action:(dispatch_block_t)action;

@end

@implementation TGStarsDataSource

- (NSString *)screenTitle {
	return TGStr_Stars_Intro_Title();
}

- (NSString *)reloadTitle {
	return TGStr_WebBrowser_Reload();
}

- (void)reloadTapped {
	[self.controller reloadTapped];
}

- (NSString *)balanceFooter {
	return TGStr_Stars_Sections_BalanceFooter();
}

- (NSString *)transactionsHeader {
	return TGStr_Stars_Sections_Transactions();
}

- (NSString *)transactionsFooter {
	TGStarsViewController *controller = self.controller;
	if (controller.transactionsFailed)
		return TGStr_Stars_Sections_TransactionsFailedFooter();
	if (controller.transactionsLoaded && !controller.transactions.count)
		return TGStr_Stars_Sections_TransactionsEmptyFooter();
	return nil;
}

- (NSString *)subscriptionsHeader {
	return self.controller.subscriptions.count ? TGStr_Stars_Intro_Subscriptions_Title() : nil;
}

- (NSString *)subscriptionsFooter {
	return self.controller.subscriptions.count ? TGStr_Stars_Sections_SubscriptionsFooter() : nil;
}

- (NSString *)giftsHeader {
	TGStarsViewController *controller = self.controller;
	return controller.giftTotal > 0
		? TGStr_Stars_Sections_GiftsReceivedCount((int)controller.giftTotal)
		: TGStr_Stars_Sections_GiftsReceived();
}

- (NSString *)giftsFooter {
	TGStarsViewController *controller = self.controller;
	if (controller.giftsLoaded && !controller.gifts.count)
		return TGStr_Stars_Sections_GiftsEmptyFooter();
	return nil;
}

- (NSString *)giftToolsHeader {
	return TGStr_Privacy_Gifts();
}

- (NSString *)giftToolsFooter {
	return TGStr_Stars_Sections_GiftToolsFooter();
}

- (NSString *)moreHeader {
	return TGStr_Common_More();
}

- (NSString *)moreFooter {
	return TGStr_Stars_Sections_MoreFooter();
}

- (NSArray *)balanceRows {
	TGStarsViewController *controller = self.controller;
	TGTheme *theme = [TGTheme shared];
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleBalance;
	data.title = TGStr_Stars_Intro_Balance();
	if (controller.balanceKnown) {
		data.detail = [controller starsText:controller.balance nanos:controller.balanceNanos signed:NO];
		data.detailColour = [theme cellDetailColour];
	} else if (controller.transactionsFailed) {
		data.detail = TGStr_SocksProxySetup_ProxyStatusUnavailable();
		data.detailColour = [theme secondaryTextColour];
	} else {
		data.detail = TGStr_SocksProxySetup_ProxyStatusChecking();
		data.detailColour = [theme secondaryTextColour];
	}
	return @[ [TGTableRow componentRowWithIdentifier:@"stars.balance" height:kStarsLineRowHeight data:data] ];
}

- (NSArray *)transactionRows {
	TGStarsViewController *controller = self.controller;
	NSMutableArray *rows = [NSMutableArray array];
	if (!controller.transactions.count) {
		NSString *text = !controller.transactionsLoaded ? TGStr_Stars_LoadingTransactions()
			: controller.transactionsFailed ? TGStr_Stars_HistoryUnavailable()
			: TGStr_Stars_NoTransactionsYet();
		[rows addObject:[self statusRowWithIdentifier:@"stars.transactions.status" text:text]];
		return rows;
	}

	__weak TGStarsViewController *weakController = controller;
	NSUInteger index = 0;
	for (NSDictionary *transaction in controller.transactions) {
		[rows addObject:[self transactionRowWithTransaction:transaction index:index controller:controller action:^{
			[weakController handleTransactionsTapAtRow:(NSInteger)index];
		}]];
		index++;
	}
	if ([controller hasMoreTransactions]) {
		NSInteger more = (NSInteger)controller.transactions.count;
		[rows addObject:[self moreRowWithIdentifier:@"stars.transactions.more"
											loading:controller.transactionsLoading
											 action:^{
			[weakController handleTransactionsTapAtRow:more];
		}]];
	}
	return rows;
}

- (NSArray *)subscriptionRows {
	TGStarsViewController *controller = self.controller;
	__weak TGStarsViewController *weakController = controller;
	NSMutableArray *rows = [NSMutableArray array];
	NSUInteger index = 0;
	for (NSDictionary *subscription in controller.subscriptions) {
		[rows addObject:[self subscriptionRowWithSubscription:subscription index:index controller:controller action:^{
			[weakController pushSubscriptionDetails:subscription];
		}]];
		index++;
	}
	return rows;
}

- (NSArray *)giftRows {
	TGStarsViewController *controller = self.controller;
	NSMutableArray *rows = [NSMutableArray array];
	if (!controller.gifts.count) {
		NSString *text = controller.giftsLoaded ? TGStr_Stars_NoGiftsYet() : TGStr_Stars_LoadingGifts();
		[rows addObject:[self statusRowWithIdentifier:@"stars.gifts.status" text:text]];
		return rows;
	}

	__weak TGStarsViewController *weakController = controller;
	NSUInteger index = 0;
	for (NSDictionary *gift in controller.gifts) {
		[rows addObject:[self giftRowWithGift:gift index:index controller:controller action:^{
			[weakController handleGiftsTapAtRow:(NSInteger)index];
		}]];
		index++;
	}
	if ([controller hasMoreGifts]) {
		NSInteger more = (NSInteger)controller.gifts.count;
		[rows addObject:[self moreRowWithIdentifier:@"stars.gifts.more"
											loading:controller.giftsLoading
											 action:^{
			[weakController handleGiftsTapAtRow:more];
		}]];
	}
	return rows;
}

- (NSArray *)giftToolRows {
	__weak TGStarsViewController *weakController = self.controller;
	NSArray *titles = @[
		TGStr_Gift_Options_Gift_Title(),
		TGStr_Stars_MyCollections(),
		TGStr_Stars_WhoCanGiftMe(),
		TGStr_Stars_GiftsOnAChannel(),
	];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)titles.count; index++) {
		[rows addObject:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"stars.gift-tool.%ld", (long)index]
														  title:titles[index]
														 detail:nil
														 action:^{
			[weakController handleGiftToolsTapAtRow:index];
		}]];
	}
	return rows;
}

- (NSArray *)moreRows {
	__weak TGStarsViewController *weakController = self.controller;
	NSArray *titles = @[
		TGStr_Stars_MenuStarPacks(),
		TGStr_Stars_Intro_Incoming(),
		TGStr_Stars_Intro_Outgoing(),
		TGStr_GroupInfo_Permissions_ChargeForMessages(),
		TGStr_AffiliateSetup_TitleJoin(),
	];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)titles.count; index++) {
		[rows addObject:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"stars.more.%ld", (long)index]
														  title:titles[index]
														 detail:nil
														 action:^{
			[weakController handleMoreTapAtRow:index];
		}]];
	}
	[rows addObject:[TGTableRow destructiveRowWithIdentifier:[NSString stringWithFormat:@"stars.more.%d", TGStarsMoreClearPaymentInfo]
													   title:TGStr_Privacy_PaymentsClearInfo()
													 enabled:YES
													  action:^{
		[weakController handleMoreTapAtRow:TGStarsMoreClearPaymentInfo];
	}]];
	return rows;
}

- (TGTableRow *)statusRowWithIdentifier:(NSString *)identifier text:(NSString *)text {
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleStatus;
	data.title = text;
	data.titleColour = [[TGTheme shared] emptyStateColour];
	return [TGTableRow componentRowWithIdentifier:identifier height:kStarsLineRowHeight data:data];
}

- (TGTableRow *)moreRowWithIdentifier:(NSString *)identifier loading:(BOOL)loading action:(dispatch_block_t)action {
	TGTheme *theme = [TGTheme shared];
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleAction;
	data.title = loading ? TGStr_Channel_NotificationLoading() : TGStr_Chat_RichText_ShowMore();
	data.titleColour = loading ? [theme secondaryTextColour] : [theme groupedActionColour];
	data.selectable = !loading;
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier height:kStarsLineRowHeight data:data];
	return loading ? row : [row tappedWith:action];
}

- (TGTableRow *)transactionRowWithTransaction:(NSDictionary *)transaction
										index:(NSUInteger)index
								   controller:(TGStarsViewController *)controller
									   action:(dispatch_block_t)action {
	NSString *name = [controller counterpartyForTransaction:transaction];
	NSString *type = transaction[@"type"];
	int64_t colourId = [type isKindOfClass:[NSString class]] ? (int64_t)[type hash] : 0;
	if (colourId < 0)
		colourId = -colourId;
	long long stars = [transaction[@"stars"] longLongValue];
	long long nanos = [transaction[@"starsNanos"] longLongValue];
	BOOL isNegative = stars < 0 || (stars == 0 && nanos < 0);

	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleItem;
	data.title = name;
	data.detail = [controller subtitleForTransaction:transaction];
	data.detailColour = [[TGTheme shared] secondaryTextColour];
	data.avatar = [TGIcons avatarWithInitials:[controller initialsForName:name] size:40 colourId:colourId];
	data.accessoryText = [controller starsText:stars nanos:nanos signed:YES];
	data.accessoryColour = isNegative ? TGColourFromHex(0xee4928) : TGColourFromHex(0x41a903);
	data.selectable = YES;
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"stars.transaction.%lu", (unsigned long)index]
													  height:kStarsItemRowHeight
														data:data];
	return [row tappedWith:action];
}

- (TGTableRow *)giftRowWithGift:(NSDictionary *)gift
						  index:(NSUInteger)index
					 controller:(TGStarsViewController *)controller
						 action:(dispatch_block_t)action {
	TGTheme *theme = [TGTheme shared];
	NSString *title = gift[@"title"];
	if (![title isKindOfClass:[NSString class]] || !title.length)
		title = TGStr_Gift_View_Title();

	NSString *sender = TGTextWithoutInvisibleEmojiModifiers([controller senderNameForGift:gift]);
	if (!sender.length)
		sender = TGStr_SendStarReactions_UserLabelAnonymous();
	NSString *date = [controller dayTextFromValue:gift[@"date"]];

	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleItem;
	data.title = title;
	data.detail = date.length
		? TGStr_Stars_From(sender, date)
		: TGStr_Stars_ChannelGifts_FromSender(sender);
	data.detailColour = [theme secondaryTextColour];
	data.avatar = [TGIcons avatarWithInitials:@"★"
										 size:40
									 colourId:[gift[@"isUnique"] boolValue] ? 4 : 2];
	if ([gift[@"isUnique"] boolValue]) {
		NSString *currency = gift[@"valueCurrency"];
		long long value = [gift[@"valueAmount"] longLongValue];
		if ([currency isKindOfClass:[NSString class]] && currency.length && value > 0) {
			data.accessoryText = [NSString stringWithFormat:@"%.2f %@", value / 100.0, currency];
			data.accessoryColour = [theme emptyStateColour];
		}
	} else {
		long long stars = [gift[@"starCount"] longLongValue];
		if (stars > 0) {
			data.accessoryText = [controller starsText:stars nanos:0 signed:YES];
			data.accessoryColour = TGColourFromHex(0x41a903);
		}
	}
	data.selectable = YES;
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"stars.gift.%lu", (unsigned long)index]
													  height:kStarsItemRowHeight
														data:data];
	return [row tappedWith:action];
}

- (TGTableRow *)subscriptionRowWithSubscription:(NSDictionary *)subscription
										  index:(NSUInteger)index
									 controller:(TGStarsViewController *)controller
										 action:(dispatch_block_t)action {
	TGTheme *theme = [TGTheme shared];
	NSString *title = [controller titleForSubscription:subscription];
	BOOL inactive = [subscription[@"isCanceled"] boolValue] || [subscription[@"isExpiring"] boolValue];
	int64_t chatId = [subscription[@"chatId"] longLongValue];
	if (chatId < 0)
		chatId = -chatId;
	long long stars = [subscription[@"stars"] longLongValue];

	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleItem;
	data.title = title;
	data.detail = [controller subtitleForSubscription:subscription];
	data.detailColour = inactive ? [theme groupedDestructiveColour] : [theme secondaryTextColour];
	data.avatar = [TGIcons avatarWithInitials:[controller initialsForName:title] size:40 colourId:chatId];
	if (stars > 0) {
		data.accessoryText = [controller starsText:stars signed:NO];
		data.accessoryColour = [theme secondaryTextColour];
	}
	data.selectable = YES;
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"stars.subscription.%lu", (unsigned long)index]
													  height:kStarsItemRowHeight
														data:data];
	return [row tappedWith:action];
}

@end
