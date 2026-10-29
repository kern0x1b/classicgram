#import "TGStarsAction.h"
#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGClient+ChatState.h"
#import "TGClient+Payments.h"
#import "TGStringTruncation.h"
#import "TGDateUtils.h"
#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGStarsDataSource.h"
#import "TGStarsScreen.h"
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

const NSInteger kStarsPageSize = 25;
const NSInteger kStarsGiftPageSize = 20;
const NSInteger kStarsGiftCollectionNameMaxLength = 12;

NSDictionary *TGStarsRow(NSString *title,
	NSString *subtitle,
	NSString *value,
	void (^block)(void)) {
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	row[@"title"] = title ?: @"";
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
	row[@"title"] = title ?: @"";
	if (badgeText.length)
		row[@"badge"] = badgeText;
	if (detailText.length)
		row[@"subtitle"] = detailText;
	if (block)
		row[@"block"] = [block copy];
	return row;
}

@implementation TGStarsViewController

- (id)init {
	TGStarsDataSource *source = [[TGStarsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGStarsScreenBuild(source); } style:TGStarsScreenStyle()];
	if (self) {
		self.transactions = [NSMutableArray array];
		self.gifts = [NSMutableArray array];
		self.subscriptions = [NSMutableArray array];
		self.transactionsOffset = @"";
		self.giftsOffset = @"";
		self.balance = [[TGClient shared] cachedStarBalance];
		self.balanceKnown = self.balance != 0;
		self.source = source;
		source.controller = self;
		[[NSNotificationCenter defaultCenter] addObserver:self
												 selector:@selector(starBalanceChanged:)
													 name:TGStarBalanceDidChangeNotification
												   object:nil];
	}
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)starBalanceChanged:(NSNotification *)notification {
	self.balance = [notification.userInfo[@"stars"] longLongValue];
	self.balanceNanos = [notification.userInfo[@"nanos"] longLongValue];
	self.balanceKnown = YES;
	[self refreshScreen];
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
	TGClient *client = [TGClient shared];
	[client
		starSubscriptionsOnlyExpiring:NO
							   offset:@""
						   completion:^(NSDictionary *page) {
							   typeof(self) strongSelf = weakSelf;
							   if (!strongSelf || strongSelf.reloadEpoch != epoch)
								   return;
							   strongSelf.subscriptionsLoading = NO;
							   strongSelf.subscriptionsLoaded = YES;
							   [strongSelf.subscriptions removeAllObjects];
							   if ([page isKindOfClass:[NSDictionary class]]) {
								   NSArray *rows = page[@"subscriptions"];
								   if ([rows isKindOfClass:[NSArray class]]) {
									   for (id row in rows) {
										   if ([row isKindOfClass:[NSDictionary class]])
											   [strongSelf.subscriptions addObject:row];
									   }
								   }
								   NSNumber *balance = page[@"balance"];
								   if ([balance isKindOfClass:[NSNumber class]] && [balance longLongValue]) {
									   strongSelf.balance = [balance longLongValue];
									   strongSelf.balanceNanos = [page[@"balanceNanos"] longLongValue];
									   strongSelf.balanceKnown = YES;
								   }
							   }
							   [strongSelf refreshScreen];
						   }];
}

- (void)loadMoreTransactions {
	if (self.transactionsLoading)
		return;
	self.transactionsLoading = YES;
	NSInteger epoch = self.reloadEpoch;
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client starTransactionsWithOffset:self.transactionsOffset
								 limit:kStarsPageSize
							completion:^(NSDictionary *page, TDError *error) {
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
								NSNumber *balance = page[@"balance"];
								if ([balance isKindOfClass:[NSNumber class]]) {
									strongSelf.balance = [balance longLongValue];
									strongSelf.balanceNanos = [page[@"balanceNanos"] longLongValue];
									strongSelf.balanceKnown = YES;
								}
								NSArray *rows = page[@"transactions"];
								if ([rows isKindOfClass:[NSArray class]]) {
									for (id row in rows) {
										if ([row isKindOfClass:[NSDictionary class]])
											[strongSelf.transactions addObject:row];
									}
								}
								NSString *next = page[@"nextOffset"];
								strongSelf.transactionsOffset = [next isKindOfClass:[NSString class]] ? next : @"";
								[strongSelf refreshScreen];
							}];
}

- (void)loadMoreGifts {
	if (self.giftsLoading)
		return;
	int64_t userId = [[TGClient shared].me[@"id"] longLongValue];
	if (!userId) {
		self.giftsLoaded = YES;
		[self refreshScreen];
		return;
	}
	self.giftsLoading = YES;
	NSInteger epoch = self.reloadEpoch;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] receivedGiftsForUser:userId
							   collectionId:0
									 offset:self.giftsOffset
									  limit:kStarsGiftPageSize
								 completion:^(NSArray *gifts, NSString *nextOffset, NSInteger total) {
									 typeof(self) strongSelf = weakSelf;
									 if (!strongSelf || strongSelf.reloadEpoch != epoch)
										 return;
									 strongSelf.giftsLoading = NO;
									 strongSelf.giftsLoaded = YES;
									 if ([gifts isKindOfClass:[NSArray class]]) {
										 for (id gift in gifts) {
											 if ([gift isKindOfClass:[NSDictionary class]])
												 [strongSelf.gifts addObject:gift];
										 }
									 }
									 strongSelf.giftTotal = total;
									 strongSelf.giftsOffset = [nextOffset isKindOfClass:[NSString class]] ? nextOffset : @"";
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

- (NSString *)counterpartyForTransaction:(NSDictionary *)transaction {
	NSString *title = transaction[@"title"];
	if ([title isKindOfClass:[NSString class]] && title.length)
		return title;
	NSString *type = transaction[@"type"];
	if ([type isKindOfClass:[NSString class]] && type.length)
		return type;
	return TGStr_Stars_Transaction_CounterpartyTelegram();
}

- (BOOL)transactionIsRefund:(NSDictionary *)transaction {
	return [transaction[@"refund"] boolValue] || [transaction[@"isRefund"] boolValue];
}

- (NSString *)subtitleForTransaction:(NSDictionary *)transaction {
	NSString *date = [self dateTextFromValue:transaction[@"date"]];
	if ([self transactionIsRefund:transaction]) {
		NSString *refund = TGStr_Stars_Transaction_Refund();
		if (date.length)
			return [NSString stringWithFormat:@"%@ · %@", refund, date];
		return refund;
	}
	return date;
}

- (NSString *)senderNameForGift:(NSDictionary *)gift {
	NSString *sender = gift[@"senderName"];
	if (![sender isKindOfClass:[NSString class]] || !sender.length) {
		int64_t senderId = [gift[@"senderId"] longLongValue];
		BOOL senderIsChat = [gift[@"senderIsChat"] boolValue];
		if (senderId)
			sender = senderIsChat ? [[TGClient shared] cachedTitleForChatId:senderId]
								   : [[TGClient shared] nameForUserId:senderId];
		else
			sender = nil;
	}
	if (![sender isKindOfClass:[NSString class]] || !sender.length)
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

- (NSString *)titleForSubscription:(NSDictionary *)subscription {
	NSString *title = subscription[@"title"];
	if ([title isKindOfClass:[NSString class]] && title.length)
		return title;
	int64_t chatId = [subscription[@"chatId"] longLongValue];
	if (chatId) {
		NSString *chatTitle = [[TGClient shared] cachedTitleForChatId:chatId];
		if (chatTitle.length)
			return chatTitle;
	}
	return TGStr_Stars_Transaction_Subscription();
}

- (NSString *)subtitleForSubscription:(NSDictionary *)subscription {
	NSString *date = [self dateTextFromValue:subscription[@"expirationDate"]];
	if ([subscription[@"isCanceled"] boolValue])
		return date.length ? TGStr_Stars_Intro_Subscriptions_Expires(date)
							: TGStr_Stars_Intro_Subscriptions_Cancelled();
	if ([subscription[@"isExpiring"] boolValue])
		return date.length ? TGStr_Stars_Intro_Subscriptions_Expires(date)
							: TGStr_Stars_Subscription_Expiring();
	return date.length ? TGStr_Stars_Intro_Subscriptions_Renews(date)
						: TGStr_Stars_Subscription_Active();
}

@end
