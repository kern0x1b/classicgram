#import "TGUpgradedGiftInfoViewController.h"
#import "TGUpgradedGiftInfoScreen.h"
#import "TGGiftValueInfoViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+UpgradedGifts.h"
#import "TGPaymentsDerivation.h"
#import "TGFriendlyError.h"
#import "TGSnackbar.h"
#import "TDError.h"
#import "TGTableRow.h"

static NSString *const kTGGiftValueRowKind = @"value";

@interface TGUpgradedGiftInfoViewController () <TGUpgradedGiftInfoScreenSource>
@property (nonatomic, copy) NSString *requestedTitle;
@property (nonatomic, copy) NSArray *infoPairs;
@property (nonatomic, copy) NSArray *valuePairs;
@property (nonatomic, copy) NSString *giftName;
@property (nonatomic, copy) NSString *fragmentUrl;
@property (nonatomic, assign) NSInteger pendingRequests;
@property (nonatomic, copy) NSDictionary *giftInfo;
@property (nonatomic, copy) NSDictionary *valueInfo;
@end

@implementation TGUpgradedGiftInfoViewController

- (instancetype)initWithGiftName:(NSString *)name title:(NSString *)title {
	__block __weak TGUpgradedGiftInfoViewController *source = nil;
	self = [super initWithBuilder:^{ return TGUpgradedGiftInfoScreenBuild(source); } style:TGUpgradedGiftInfoScreenStyle()];
	if (self) {
		source = self;
		_giftName = [name copy];
		_requestedTitle = [title copy];
		_infoPairs = @[];
		_valuePairs = @[];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self load];
}

- (NSString *)giftScreenTitle {
	return self.requestedTitle.length ? self.requestedTitle : TGStr_Gift_View_Title();
}

- (NSString *)formattedAmount:(long long)amount currency:(NSString *)currency {
	if (!currency.length || amount <= 0)
		return nil;
	return [NSString stringWithFormat:@"%@ %@", TGPayDecimalAmount(amount, currency), currency];
}

- (NSString *)formattedDate:(long long)timestamp {
	if (timestamp <= 0)
		return nil;
	return [NSDateFormatter localizedStringFromDate:
			[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]
										  dateStyle:NSDateFormatterMediumStyle
										  timeStyle:NSDateFormatterNoStyle];
}

- (void)load {
	if (!self.giftName.length) {
		[self applyResults];
		return;
	}
	self.pendingRequests = 2;
	__weak typeof(self) weakSelf = self;

	[[TGClient shared] upgradedGiftInfoForName:self.giftName completion:^(NSDictionary *info, TDError *error) {
		TGUpgradedGiftInfoViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil)
				[TGSnackbar showInView:strongSelf.view text:TGFriendlyErrorText(error.message, TGStr_Gift_View_LoadFailed()) seconds:2 onCommit:nil];
			strongSelf.giftInfo = info;
		if (--strongSelf.pendingRequests <= 0)
			[strongSelf applyResults];
	}];

	[[TGClient shared] upgradedGiftValueInfoForName:self.giftName completion:^(NSDictionary *value, TDError *error) {
		TGUpgradedGiftInfoViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil)
				[TGSnackbar showInView:strongSelf.view text:TGFriendlyErrorText(error.message, TGStr_Gift_View_LoadFailed()) seconds:2 onCommit:nil];
			strongSelf.valueInfo = value;
		if (--strongSelf.pendingRequests <= 0)
			[strongSelf applyResults];
	}];
}

- (void)applyResults {
	NSMutableArray *rows = [NSMutableArray array];
	NSMutableArray *valueRows = [NSMutableArray array];
	self.fragmentUrl = nil;

	if (!self.giftInfo && !self.valueInfo) {
		self.infoPairs = rows;
		self.valuePairs = valueRows;
		[self refreshScreen];
		return;
	}

	NSString *modelName = self.giftInfo[@"modelName"];
	if (modelName.length)
		[rows addObject:@[ TGStr_Gift_Unique_Model(), modelName ]];

	NSString *symbolName = self.giftInfo[@"symbolName"];
	if (symbolName.length)
		[rows addObject:@[ TGStr_Gift_Unique_Symbol(), symbolName ]];

	NSString *backdropName = self.giftInfo[@"backdropName"];
	if (backdropName.length)
		[rows addObject:@[ TGStr_Gift_Unique_Backdrop(), backdropName ]];

	long long number = [self.giftInfo[@"number"] longLongValue];
	long long total = [self.giftInfo[@"totalCount"] longLongValue];
	if (number > 0) {
		NSString *edition = total > 0
			? [NSString stringWithFormat:@"#%lld of %lld", number, total]
			: [NSString stringWithFormat:@"#%lld", number];
		[rows addObject:@[ TGStr_Gift_Unique_Availability(), edition ]];
	}

	BOOL haveValueInfo = [self.valueInfo[@"currency"] length] > 0;
	NSString *currency = haveValueInfo ? self.valueInfo[@"currency"] : self.giftInfo[@"valueCurrency"];
	long long value = haveValueInfo
		? [self.valueInfo[@"value"] longLongValue]
		: [self.giftInfo[@"valueAmount"] longLongValue];
	NSString *marketValue = [self formattedAmount:value currency:currency];
	if (marketValue.length) {
		[rows addObject:@[
			[self.valueInfo[@"isAverage"] boolValue]
				? TGStr_Gift_Estimated_Value()
				: TGStr_Gift_View_Value(),
			marketValue,
			kTGGiftValueRowKind,
		]];
	}

	NSString *initialSaleDate = [self formattedDate:[self.valueInfo[@"initialSaleDate"] longLongValue]];
	if (initialSaleDate.length)
		[valueRows addObject:@[ TGStr_Gift_Value_InitialSale(), initialSaleDate ]];

	NSString *initialPrice = [self formattedAmount:[self.valueInfo[@"initialSalePrice"] longLongValue]
										  currency:self.valueInfo[@"currency"]];
	if (initialPrice.length)
		[valueRows addObject:@[ TGStr_Gift_Value_InitialPrice(), initialPrice ]];

	NSString *lastSaleDate = [self formattedDate:[self.valueInfo[@"lastSaleDate"] longLongValue]];
	if (lastSaleDate.length)
		[valueRows addObject:@[ TGStr_Gift_Value_LastSale(), lastSaleDate ]];

	NSString *lastSalePrice = [self formattedAmount:[self.valueInfo[@"lastSalePrice"] longLongValue]
										   currency:self.valueInfo[@"currency"]];
	if (lastSalePrice.length) {
		[valueRows addObject:@[ TGStr_Gift_Value_LastPrice(), lastSalePrice ]];
	}

	NSString *averagePrice = [self formattedAmount:[self.valueInfo[@"averageSalePrice"] longLongValue]
										  currency:self.valueInfo[@"currency"]];
	if (averagePrice.length)
		[valueRows addObject:@[ TGStr_Gift_Value_AveragePrice(), averagePrice ]];

	NSInteger telegramListed = [self.valueInfo[@"telegramListedCount"] integerValue];
	NSInteger fragmentListed = [self.valueInfo[@"fragmentListedCount"] integerValue];
	if (telegramListed > 0 || fragmentListed > 0) {
		[valueRows addObject:@[ TGStr_Gift_Options_Gift_Resale(),
			[NSString stringWithFormat:@"%d", (int)(telegramListed + fragmentListed)] ]];
	}

	NSString *url = self.valueInfo[@"fragmentUrl"];
	if (url.length) {
		self.fragmentUrl = url;
		[valueRows addObject:@[ TGStr_Gift_UnavailableAction_OpenFragment(), @"",
			TGGiftValueInfoFragmentRowKind ]];
	}

	self.infoPairs = rows;
	self.valuePairs = valueRows;
	[self refreshScreen];
}

- (NSArray *)giftRows {
	BOOL hasValueRows = self.valuePairs.count > 0;
	NSMutableArray *result = [NSMutableArray array];
	NSInteger index = 0;
	for (NSArray *pair in self.infoPairs) {
		NSString *identifier = [NSString stringWithFormat:@"gift_%ld", (long)index];
		index++;
		NSString *title = pair.firstObject ?: @"";
		NSString *detail = pair.count > 1 ? pair[1] : @"";
		BOOL isValueRow = pair.count > 2 && [pair[2] isEqualToString:kTGGiftValueRowKind];
		if (isValueRow && hasValueRows) {
			__weak typeof(self) weakSelf = self;
			[result addObject:[TGTableRow disclosureRowWithIdentifier:identifier title:title detail:detail action:^{
				TGUpgradedGiftInfoViewController *strongSelf = weakSelf;
				if (strongSelf)
					[strongSelf openValueInfo];
			}]];
			continue;
		}
		[result addObject:[TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO]];
	}
	return result;
}

- (void)openValueInfo {
	TGGiftValueInfoViewController *info = [[TGGiftValueInfoViewController alloc]
		initWithRows:self.valuePairs fragmentUrl:self.fragmentUrl];
	[self.navigationController pushViewController:info animated:YES];
}

@end
