#import "TGCollectibleInfoDataSource.h"
#import "TDLib.h"
#import "TGStarGiftService.h"
#import "TGFriendlyError.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGPaymentsDerivation.h"
#import "TGLocalization.h"
#import "TGTableScreenController.h"
#import "TGWebViewController.h"

@interface TGCollectibleInfoDataSource ()
@property (nonatomic, strong) TDCollectibleItemType *collectibleType;
@property (nonatomic, assign) BOOL infoLoaded;
@property (nonatomic, assign) long long purchaseTimestamp;
@property (nonatomic, copy) NSString *cryptoText;
@property (nonatomic, copy) NSString *fiatText;
@property (nonatomic, copy) NSString *fragmentUrl;
@end

@implementation TGCollectibleInfoDataSource

- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title {
	self = [super init];
	if (self) {
		_collectibleType = type;
		_screenTitle = [title copy];
	}
	return self;
}

- (NSString *)formattedAmount:(long long)amount currency:(NSString *)currency {
	if (!currency.length)
		return nil;
	return [NSString stringWithFormat:@"%@ %@", TGPayDecimalAmount(amount, currency), currency];
}

- (void)load {
	__weak typeof(self) weakSelf = self;
	[TGStarGiftService collectibleItemInfoWithType:self.collectibleType completion:^(TDCollectibleItemInfo *info, TDError *error) {
		TGCollectibleInfoDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDError *failure = error;
		if (!failure && info && !info.currency.length)
			failure = [[TDError alloc] initWithCode:500 message:@"CURRENCY_MISSING"];
		if (failure != nil) {
			[TGSnackbar showInView:strongSelf.controller.view text:TGFriendlyErrorText(failure.message, TGStr_Gift_View_LoadFailed()) seconds:2 onCommit:nil];
			info = nil;
		}
		[strongSelf applyInfo:info];
		[strongSelf.controller refreshScreen];
	}];
}

- (void)applyInfo:(TDCollectibleItemInfo *)info {
	self.fragmentUrl = nil;
	self.infoLoaded = info != nil;

	if (!info)
		return;

	self.purchaseTimestamp = info.purchaseDate;

	NSString *cryptoCurrency = info.cryptocurrency;
	long long cryptoAmount = info.cryptocurrencyAmount;
	self.cryptoText = (cryptoCurrency.length && cryptoAmount > 0)
		? [NSString stringWithFormat:@"~%.4f %@", cryptoAmount / 1000000000.0, cryptoCurrency]
		: @"";

	self.fiatText = [self formattedAmount:info.amount currency:info.currency];

	NSString *url = info.url;
	self.fragmentUrl = url.length ? url : nil;
}

- (BOOL)collectibleIsPhone {
	return [self.collectibleType isKindOfClass:TDCollectibleItemTypePhoneNumber.class];
}

- (BOOL)hasPhoneInfo {
	return self.infoLoaded && [self collectibleIsPhone];
}

- (BOOL)hasUsernameInfo {
	return self.infoLoaded && ![self collectibleIsPhone];
}

- (long long)purchaseDate {
	return self.purchaseTimestamp;
}

- (NSString *)storeName {
	return TGStr_CollectibleItemInfo_StoreName();
}

- (BOOL)hasFragmentUrl {
	return self.fragmentUrl.length > 0;
}

- (void)learnMore {
	if (!self.fragmentUrl.length)
		return;
	[TGWebViewController openURLString:self.fragmentUrl fromViewController:self.controller];
}

@end
