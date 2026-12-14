#import "TGStarsAction.h"
#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGClient+ChatState.h"
#import "TGNotificationCatalog.h"
#import "TGStringTruncation.h"
#import "TGPlainEmojiText.h"
#import "TGDateUtils.h"
#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGStarGiftService.h"
#import "TGStarsService.h"
#import "TGStarsDerivation.h"
#import "TGPaymentsDerivation.h"
#import "TGSnackbar.h"
#import "TGFriendlyError.h"
#import "TDLib.h"
#import "TGStarsOverviewListBridge.h"
#import "TGStarsOverviewModels.h"
#import "TGStarsRowData.h"
#import "TGStarsRowModel.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Premium.h"
#import "TGClient+Payments.h"
#import "TDError.h"
#import "TGClient+ChatList.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPlainEmojiText.h"
#import "TGHexColour.h"
#import "TGContactsService.h"
#import "TGChatService.h"
#import "TGSettingsService.h"

const NSInteger kStarsPageSize = 25;
const NSInteger kStarsGiftPageSize = 20;
const NSInteger kStarsGiftCollectionNameMaxLength = 12;

static const NSInteger kStarsItemRowHeight = 51;
static const NSInteger kStarsLineRowHeight = 44;

NSDictionary *TGStarsRow(NSString *title,
	NSString *subtitle,
	NSString *value,
	void (^block)(void)) {
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	row[@"title"] = title;
	if (subtitle.length)
		row[@"subtitle"] = subtitle;
	if (value.length)
		row[@"value"] = value;
	if (block)
		row[@"block"] = [block copy];
	return row;
}

NSDictionary *TGStarsBadgeRow(NSString *title,
	NSString *badgeText,
	NSString *detailText,
	void (^block)(void)) {
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	row[@"title"] = title;
	if (badgeText.length)
		row[@"badge"] = badgeText;
	if (detailText.length)
		row[@"subtitle"] = detailText;
	if (block)
		row[@"block"] = [block copy];
	return row;
}

@interface TGStarsViewController () <TGStarsOverviewListHandler>
@property (nonatomic, strong) TGStarsOverviewListBridge *list;
- (void)refreshFromList;
@end

@implementation TGStarsViewController

- (id)init {
	TGStarsOverviewListBridge *list = [[TGStarsOverviewListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.transactions = [NSMutableArray array];
		self.gifts = [NSMutableArray array];
		self.subscriptions = [NSMutableArray array];
		self.transactionsOffset = @"";
		self.giftsOffset = @"";
		self.balance = [TGStarsService cachedStarBalance];
		self.balanceKnown = self.balance != 0;
		__weak typeof(self) weakSelf = self;
		self.starBalanceObserverToken = [TGStarBalanceDidChange
			observeOnMainQueue:^(TGStarBalanceDidChangePayload *payload) {
				TGStarsViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				strongSelf.balance = payload.stars;
				strongSelf.balanceNanos = payload.nanos;
				strongSelf.balanceKnown = YES;
				[strongSelf refreshScreen];
			}];
	}
	return self;
}

- (void)dealloc {
	if (self.starBalanceObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.starBalanceObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	self.title = TGStr_Stars_Intro_Title();
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.separatorColor = [[TGTheme shared] groupedSeparatorColour];
	if (self.navigationController.navigationBar)
		[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];

	[self loadFirstPages];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if ([self.tableView indexPathForSelectedRow])
		[self.tableView deselectRowAtIndexPath:[self.tableView indexPathForSelectedRow]
									  animated:animated];
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	if (self.opensGiftCatalogue && !self.cataloguePushed) {
		self.cataloguePushed = YES;
		[self pushGiftCatalogue];
		return;
	}
	if (self.opensStarPacks && !self.starPacksPushed) {
		self.starPacksPushed = YES;
		[self pushStarPacks];
	}
}

- (void)reloadTapped {
	self.reloadEpoch = self.reloadEpoch + 1;
	[self.transactions removeAllObjects];
	[self.gifts removeAllObjects];
	[self.subscriptions removeAllObjects];
	self.subscriptionsLoaded = NO;
	self.subscriptionsLoading = NO;
	self.transactionsOffset = @"";
	self.giftsOffset = @"";
	self.transactionsLoaded = NO;
	self.transactionsFailed = NO;
	self.transactionsLoading = NO;
	self.giftsLoaded = NO;
	self.giftsLoading = NO;
	self.giftTotal = 0;
	[self refreshScreen];
	[self loadFirstPages];
}

#pragma mark - loading

- (void)loadFirstPages {
	[self loadMoreTransactions];
	[self loadMoreGifts];
	[self loadSubscriptions];
}

- (void)loadSubscriptions {
	if (self.subscriptionsLoading)
		return;
	self.subscriptionsLoading = YES;
	NSInteger epoch = self.reloadEpoch;
	__weak typeof(self) weakSelf = self;
	[TGStarsService starSubscriptionsWithCompletion:^(TDStarSubscriptions *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || strongSelf.reloadEpoch != epoch)
			return;
		strongSelf.subscriptionsLoading = NO;
		strongSelf.subscriptionsLoaded = YES;
		[strongSelf.subscriptions removeAllObjects];
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGFriendlyErrorText(error.message, TGStr_Stars_BalanceLoadFailed())
						   seconds:2
						  onCommit:nil];
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf.subscriptions addObjectsFromArray:result.subscriptions];
		strongSelf.balance = result.starAmount.starCount;
		strongSelf.balanceNanos = result.starAmount.nanostarCount;
		strongSelf.balanceKnown = YES;
		[strongSelf refreshScreen];
	}];
}

- (void)loadMoreTransactions {
	if (self.transactionsLoading)
		return;
	self.transactionsLoading = YES;
	NSInteger epoch = self.reloadEpoch;
	__weak typeof(self) weakSelf = self;
	[TGStarsService starTransactionsWithDirection:nil offset:self.transactionsOffset limit:kStarsPageSize completion:^(TDStarTransactions *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || strongSelf.reloadEpoch != epoch)
			return;
		strongSelf.transactionsLoading = NO;
		strongSelf.transactionsLoaded = YES;
		if (error != nil) {
			strongSelf.transactionsFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.transactionsFailed = NO;
		strongSelf.balance = result.starAmount.starCount;
		strongSelf.balanceNanos = result.starAmount.nanostarCount;
		strongSelf.balanceKnown = YES;
		[strongSelf.transactions addObjectsFromArray:result.transactions];
		strongSelf.transactionsOffset = result.nextOffset;
		[strongSelf refreshScreen];
	}];
}

- (void)loadMoreGifts {
	if (self.giftsLoading)
		return;
	int64_t userId = [[TGSettingsService me][@"id"] longLongValue];
	if (!userId) {
		self.giftsLoaded = YES;
		[self refreshScreen];
		return;
	}
	self.giftsLoading = YES;
	NSInteger epoch = self.reloadEpoch;
	__weak typeof(self) weakSelf = self;
	[TGStarGiftService receivedGiftsForCurrentUserWithCollectionId:0
															offset:self.giftsOffset
															 limit:(int32_t)kStarsGiftPageSize
														completion:^(TDReceivedGifts *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || strongSelf.reloadEpoch != epoch)
			return;
		strongSelf.giftsLoading = NO;
		strongSelf.giftsLoaded = YES;
		if (error != nil) {
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf.gifts addObjectsFromArray:result.gifts];
		strongSelf.giftTotal = result.totalCount;
		strongSelf.giftsOffset = result.nextOffset;
		[strongSelf refreshScreen];
	}];
}

- (BOOL)hasMoreTransactions {
	return self.transactions.count > 0 && self.transactionsOffset.length > 0;
}

- (BOOL)hasMoreGifts {
	return self.gifts.count > 0 && self.giftsOffset.length > 0;
}

#pragma mark - formatting

- (NSString *)formattedNumber:(NSNumber *)value {
	if (![value isKindOfClass:[NSNumber class]])
		return @"-";
	long long raw = [value longLongValue];
	if (raw >= 1000 || raw <= -1000) {
		static NSNumberFormatter *formatter = nil;
		if (!formatter) {
			formatter = [[NSNumberFormatter alloc] init];
			formatter.numberStyle = NSNumberFormatterDecimalStyle;
		}
		NSString *text = [formatter stringFromNumber:@(raw)];
		if (text.length)
			return text;
	}
	return [NSString stringWithFormat:@"%lld", raw];
}

- (NSString *)starsText:(long long)stars signed:(BOOL)withSign {
	return [self starsText:stars nanos:0 signed:withSign];
}

- (NSString *)starsText:(long long)stars nanos:(long long)nanos signed:(BOOL)withSign {
	BOOL isPositive = stars > 0 || (stars == 0 && nanos > 0);
	NSString *text = [self formattedNumber:@(stars)];
	long long fraction = llabs(nanos) / 10000000;
	if (fraction > 0)
		text = [text stringByAppendingFormat:@".%lld", fraction];
	return [NSString stringWithFormat:@"%@%@ ★", (withSign && isPositive) ? @"+" : @"", text];
}

- (NSString *)dayTextFromValue:(NSNumber *)value {
	if (![value isKindOfClass:[NSNumber class]] || ![value doubleValue])
		return @"";
	return [TGDateUtils stringForFullDate:(int)[value doubleValue]];
}

- (NSString *)dateTextFromValue:(NSNumber *)value {
	if (![value isKindOfClass:[NSNumber class]] || ![value doubleValue])
		return @"";
	return [TGDateUtils stringForFullDateAndTime:(int)[value doubleValue]];
}

- (NSString *)counterpartyForTransaction:(TDStarTransaction *)transaction {
	NSString *title = TGStarsTransactionProductTitle(transaction);
	if (title.length)
		return title;
	TDMessageSender *partner = TGStarsTransactionPartner(transaction);
	if ([partner isKindOfClass:TDMessageSenderChat.class])
		title = [TGChatService cachedTitleForChatId:((TDMessageSenderChat *)partner).chatId];
	else if ([partner isKindOfClass:TDMessageSenderUser.class])
		title = [TGContactsService nameForUserId:((TDMessageSenderUser *)partner).userId];
	if (title.length)
		return title;
	title = TGPayHumanType(TGStarsTransactionTypeName(transaction));
	if (title.length)
		return title;
	return TGStr_Stars_Transaction_CounterpartyTelegram();
}

- (NSString *)subtitleForTransaction:(TDStarTransaction *)transaction {
	NSString *date = [self dateTextFromValue:@(transaction.date)];
	if (transaction.isRefund) {
		NSString *refund = TGStr_Stars_Transaction_Refund();
		if (date.length)
			return [NSString stringWithFormat:@"%@ · %@", refund, date];
		return refund;
	}
	return date;
}

- (NSString *)senderNameForGift:(TDReceivedGift *)gift {
	NSString *sender = nil;
	TDMessageSender *senderId = gift.senderId;
	if ([senderId isKindOfClass:TDMessageSenderChat.class])
		sender = [TGChatService cachedTitleForChatId:((TDMessageSenderChat *)senderId).chatId];
	else if ([senderId isKindOfClass:TDMessageSenderUser.class])
		sender = [TGContactsService nameForUserId:((TDMessageSenderUser *)senderId).userId];
	if (!sender.length)
		return nil;
	return sender;
}

- (NSString *)initialsForName:(NSString *)name {
	if (!name.length)
		return @"★";
	return [TGSafeFirstCharacter(name) uppercaseString];
}

- (NSString *)periodTextForSeconds:(long long)seconds {
	if (seconds >= 31000000)
		return TGStr_Stars_Subscription_PeriodYear();
	if (seconds >= 2500000)
		return TGStr_Stars_Subscription_PeriodMonth();
	if (seconds >= 600000)
		return TGStr_Stars_Subscription_PeriodWeek();
	if (seconds >= 86400)
		return TGStr_Stars_Subscription_PeriodDays((NSInteger)(seconds / 86400));
	return TGStr_Stars_Subscription_PeriodGeneric();
}

- (NSString *)titleForSubscription:(TDStarSubscription *)subscription {
	NSString *title = TGStarsSubscriptionBotTitle(subscription);
	if (title.length)
		return title;
	int64_t chatId = subscription.chatId;
	if (chatId) {
		NSString *chatTitle = [TGChatService cachedTitleForChatId:chatId];
		if (chatTitle.length)
			return chatTitle;
	}
	return TGStr_Stars_Transaction_Subscription();
}

- (NSString *)subtitleForSubscription:(TDStarSubscription *)subscription {
	NSString *date = [self dateTextFromValue:@(subscription.expirationDate)];
	if (subscription.isCanceled)
		return date.length ? TGStr_Stars_Intro_Subscriptions_Expires(date)
							: TGStr_Stars_Intro_Subscriptions_Cancelled();
	if (subscription.isExpiring)
		return date.length ? TGStr_Stars_Intro_Subscriptions_Expires(date)
							: TGStr_Stars_Subscription_Expiring();
	return date.length ? TGStr_Stars_Intro_Subscriptions_Renews(date)
						: TGStr_Stars_Subscription_Active();
}

- (void)refreshScreen {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		TGStarsViewController *strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshFromList];
	}];
}

- (void)refreshFromList {
	[super refreshScreen];
}

- (NSString *)screenTitle {
	return TGStr_Stars_Intro_Title();
}

- (NSString *)reloadTitle {
	return TGStr_WebBrowser_Reload();
}

- (NSString *)balanceFooter {
	return TGStr_Stars_Sections_BalanceFooter();
}

- (NSString *)transactionsHeader {
	return TGStr_Stars_Sections_Transactions();
}

- (NSString *)transactionsFooter {
	if (self.transactionsFailed)
		return TGStr_Stars_Sections_TransactionsFailedFooter();
	if (self.transactionsLoaded && !self.transactions.count)
		return TGStr_Stars_Sections_TransactionsEmptyFooter();
	return nil;
}

- (NSString *)subscriptionsHeader {
	return self.subscriptions.count ? TGStr_Stars_Intro_Subscriptions_Title() : nil;
}

- (NSString *)subscriptionsFooter {
	return self.subscriptions.count ? TGStr_Stars_Sections_SubscriptionsFooter() : nil;
}

- (NSString *)giftsHeader {
	return self.giftTotal > 0
		? TGStr_Stars_Sections_GiftsReceivedCount((int)self.giftTotal)
		: TGStr_Stars_Sections_GiftsReceived();
}

- (NSString *)giftsFooter {
	return self.giftsLoaded && !self.gifts.count ? TGStr_Stars_Sections_GiftsEmptyFooter() : nil;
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

- (TGStarsRowData *)statusSlotWithText:(NSString *)text {
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleStatus;
	data.title = text;
	data.titleColour = [[TGTheme shared] emptyStateColour];
	return data;
}

- (TGStarsRowData *)moreSlotWithLoading:(BOOL)loading {
	TGTheme *theme = [TGTheme shared];
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleAction;
	data.title = loading ? TGStr_Channel_NotificationLoading() : TGStr_Chat_RichText_ShowMore();
	data.titleColour = loading ? [theme secondaryTextColour] : [theme groupedActionColour];
	data.selectable = !loading;
	return data;
}

- (TGStarsRowData *)balanceSlot {
	TGTheme *theme = [TGTheme shared];
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleBalance;
	data.title = TGStr_Stars_Intro_Balance();
	if (self.balanceKnown) {
		data.detail = [self starsText:self.balance nanos:self.balanceNanos signed:NO];
		data.detailColour = [theme cellDetailColour];
	} else if (self.transactionsFailed) {
		data.detail = TGStr_SocksProxySetup_ProxyStatusUnavailable();
		data.detailColour = [theme secondaryTextColour];
	} else {
		data.detail = TGStr_SocksProxySetup_ProxyStatusChecking();
		data.detailColour = [theme secondaryTextColour];
	}
	return data;
}

- (TGStarsRowData *)transactionSlotWithTransaction:(TDStarTransaction *)transaction {
	NSString *name = [self counterpartyForTransaction:transaction];
	int64_t colourId = (int64_t)[TGStarsTransactionTypeName(transaction) hash];
	if (colourId < 0)
		colourId = -colourId;
	long long stars = transaction.starAmount.starCount;
	long long nanos = transaction.starAmount.nanostarCount;
	BOOL isNegative = stars < 0 || (stars == 0 && nanos < 0);
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleItem;
	data.title = name;
	data.detail = [self subtitleForTransaction:transaction];
	data.detailColour = [[TGTheme shared] secondaryTextColour];
	data.avatar = [TGIcons avatarWithInitials:[self initialsForName:name] size:40 colourId:colourId];
	data.accessoryText = [self starsText:stars nanos:nanos signed:YES];
	data.accessoryColour = isNegative ? TGColourFromHex(0xee4928) : TGColourFromHex(0x41a903);
	data.selectable = YES;
	return data;
}

- (TGStarsRowData *)giftSlotWithGift:(TDReceivedGift *)gift {
	TGTheme *theme = [TGTheme shared];
	TDUpgradedGift *unique = TGStarsReceivedUpgradedGift(gift);
	TDGift *regular = TGStarsReceivedRegularGift(gift);
	NSString *title = unique.title.length ? unique.title : TGStr_Gift_View_Title();
	NSString *sender = TGTextWithoutInvisibleEmojiModifiers([self senderNameForGift:gift]);
	if (!sender.length)
		sender = TGStr_SendStarReactions_UserLabelAnonymous();
	NSString *date = [self dayTextFromValue:@(gift.date)];
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleItem;
	data.title = title;
	data.detail = date.length ? TGStr_Stars_From(sender, date) : TGStr_Stars_ChannelGifts_FromSender(sender);
	data.detailColour = [theme secondaryTextColour];
	data.avatar = [TGIcons avatarWithInitials:@"★" size:40 colourId:unique ? 4 : 2];
	if (unique) {
		NSString *currency = unique.valueCurrency;
		long long value = unique.valueAmount;
		if (currency.length && value > 0) {
			data.accessoryText = [NSString stringWithFormat:@"%.2f %@", value / 100.0, currency];
			data.accessoryColour = [theme emptyStateColour];
		}
	} else {
		long long stars = regular.starCount;
		if (stars > 0) {
			data.accessoryText = [self starsText:stars nanos:0 signed:YES];
			data.accessoryColour = TGColourFromHex(0x41a903);
		}
	}
	data.selectable = YES;
	return data;
}

- (TGStarsRowData *)subscriptionSlotWithSubscription:(TDStarSubscription *)subscription {
	TGTheme *theme = [TGTheme shared];
	NSString *title = [self titleForSubscription:subscription];
	BOOL inactive = subscription.isCanceled || subscription.isExpiring;
	int64_t chatId = subscription.chatId;
	if (chatId < 0)
		chatId = -chatId;
	long long stars = subscription.pricing.starCount;
	TGStarsRowData *data = [[TGStarsRowData alloc] init];
	data.style = TGStarsRowStyleItem;
	data.title = title;
	data.detail = [self subtitleForSubscription:subscription];
	data.detailColour = inactive ? [theme groupedDestructiveColour] : [theme secondaryTextColour];
	data.avatar = [TGIcons avatarWithInitials:[self initialsForName:title] size:40 colourId:chatId];
	if (stars > 0) {
		data.accessoryText = [self starsText:stars signed:NO];
		data.accessoryColour = [theme secondaryTextColour];
	}
	data.selectable = YES;
	return data;
}

- (NSDictionary *)modelsByList {
	NSMutableArray *balance = [NSMutableArray array];
	[balance addObject:[TGStarsRowModel modelWithSlot:[self balanceSlot] height:kStarsLineRowHeight index:0 enabled:NO]];

	NSMutableArray *transactions = [NSMutableArray array];
	if (!self.transactions.count) {
		NSString *text = !self.transactionsLoaded ? TGStr_Stars_LoadingTransactions()
			: self.transactionsFailed ? TGStr_Stars_HistoryUnavailable()
			: TGStr_Stars_NoTransactionsYet();
		[transactions addObject:[TGStarsRowModel modelWithSlot:[self statusSlotWithText:text] height:kStarsLineRowHeight index:0 enabled:NO]];
	} else {
		NSUInteger index = 0;
		for (TDStarTransaction *transaction in self.transactions) {
			[transactions addObject:[TGStarsRowModel modelWithSlot:[self transactionSlotWithTransaction:transaction] height:kStarsItemRowHeight index:(NSInteger)index enabled:YES]];
			index++;
		}
		if ([self hasMoreTransactions]) {
			NSInteger more = (NSInteger)self.transactions.count;
			[transactions addObject:[TGStarsRowModel modelWithSlot:[self moreSlotWithLoading:self.transactionsLoading] height:kStarsLineRowHeight index:more enabled:!self.transactionsLoading]];
		}
	}

	NSMutableArray *subscriptions = [NSMutableArray array];
	NSUInteger subscriptionIndex = 0;
	for (TDStarSubscription *subscription in self.subscriptions) {
		[subscriptions addObject:[TGStarsRowModel modelWithSlot:[self subscriptionSlotWithSubscription:subscription] height:kStarsItemRowHeight index:(NSInteger)subscriptionIndex enabled:YES]];
		subscriptionIndex++;
	}

	NSMutableArray *gifts = [NSMutableArray array];
	if (!self.gifts.count) {
		NSString *text = self.giftsLoaded ? TGStr_Stars_NoGiftsYet() : TGStr_Stars_LoadingGifts();
		[gifts addObject:[TGStarsRowModel modelWithSlot:[self statusSlotWithText:text] height:kStarsLineRowHeight index:0 enabled:NO]];
	} else {
		NSUInteger index = 0;
		for (TDReceivedGift *gift in self.gifts) {
			[gifts addObject:[TGStarsRowModel modelWithSlot:[self giftSlotWithGift:gift] height:kStarsItemRowHeight index:(NSInteger)index enabled:YES]];
			index++;
		}
		if ([self hasMoreGifts]) {
			NSInteger more = (NSInteger)self.gifts.count;
			[gifts addObject:[TGStarsRowModel modelWithSlot:[self moreSlotWithLoading:self.giftsLoading] height:kStarsLineRowHeight index:more enabled:!self.giftsLoading]];
		}
	}

	NSMutableArray *giftTools = [NSMutableArray array];
	NSArray *giftToolTitles = @[
		TGStr_Gift_Options_Gift_Title(),
		TGStr_Stars_MyCollections(),
		TGStr_Stars_WhoCanGiftMe(),
		TGStr_Stars_GiftsOnAChannel(),
	];
	for (NSInteger index = 0; index < (NSInteger)giftToolTitles.count; index++)
		[giftTools addObject:[TGStarsRowModel modelWithTitle:giftToolTitles[index] index:index destructive:NO]];

	NSMutableArray *more = [NSMutableArray array];
	NSArray *moreTitles = @[
		TGStr_Stars_MenuStarPacks(),
		TGStr_Stars_Intro_Incoming(),
		TGStr_Stars_Intro_Outgoing(),
		TGStr_GroupInfo_Permissions_ChargeForMessages(),
		TGStr_AffiliateSetup_TitleJoin(),
	];
	for (NSInteger index = 0; index < (NSInteger)moreTitles.count; index++)
		[more addObject:[TGStarsRowModel modelWithTitle:moreTitles[index] index:index destructive:NO]];
	[more addObject:[TGStarsRowModel modelWithTitle:TGStr_Privacy_PaymentsClearInfo() index:TGStarsMoreClearPaymentInfo destructive:YES]];

	return @{ @"balanceRows": balance, @"transactionRows": transactions, @"subscriptionRows": subscriptions,
		@"giftRows": gifts, @"giftToolRows": giftTools, @"moreRows": more };
}

- (void)loadModelsWithCompletion:(void (^)(TGStarsOverviewModels *container, NSError *error))completion {
	NSDictionary *modelsByList = [self modelsByList];
	TGStarsOverviewModels *container = [[TGStarsOverviewModels alloc] init];
	container.balanceRows = modelsByList[@"balanceRows"];
	container.transactionRows = modelsByList[@"transactionRows"];
	container.subscriptionRows = modelsByList[@"subscriptionRows"];
	container.giftRows = modelsByList[@"giftRows"];
	container.giftToolRows = modelsByList[@"giftToolRows"];
	container.moreRows = modelsByList[@"moreRows"];
	completion(container, nil);
}

- (void)selectTransactionRowsModel:(TGStarsRowModel *)model {
	[self handleTransactionsTapAtRow:(NSInteger)model.index];
}

- (void)selectGiftRowsModel:(TGStarsRowModel *)model {
	[self handleGiftsTapAtRow:(NSInteger)model.index];
}

- (void)selectSubscriptionRowsModel:(TGStarsRowModel *)model {
	if (model.index < 0 || (NSUInteger)model.index >= self.subscriptions.count)
		return;
	[self pushSubscriptionDetails:self.subscriptions[(NSUInteger)model.index]];
}

- (void)selectGiftToolRowsModel:(TGStarsRowModel *)model {
	[self handleGiftToolsTapAtRow:(NSInteger)model.index];
}

- (void)selectMoreRowsModel:(TGStarsRowModel *)model {
	[self handleMoreTapAtRow:(NSInteger)model.index];
}

@end
