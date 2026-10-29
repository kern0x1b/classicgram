#import "TGCollectibleInfoDataSource.h"
#import "TGClient+Collectibles.h"
#import "TGStrings.h"
#import "TGPaymentsDerivation.h"
#import "TGLocalization.h"
#import "TGTableScreenController.h"
#import "TGWebViewController.h"

@interface TGCollectibleInfoDataSource ()
@property (nonatomic, copy) NSDictionary *collectibleType;
@property (nonatomic, assign) BOOL infoLoaded;
@property (nonatomic, assign) long long purchaseTimestamp;
@property (nonatomic, copy) NSString *cryptoText;
@property (nonatomic, copy) NSString *fiatText;
@property (nonatomic, copy) NSString *fragmentUrl;
@end

@implementation TGCollectibleInfoDataSource

- (instancetype)initWithCollectibleType:(NSDictionary *)type title:(NSString *)title {
	self = [super init];
	if (self) {
		_collectibleType = [type copy];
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
	void (^completion)(NSDictionary *) = ^(NSDictionary *info) {
		TGCollectibleInfoDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf applyInfo:info];
		[strongSelf.controller refreshScreen];
	};

	NSString *username = self.collectibleType[@"username"];
	NSString *phone = self.collectibleType[@"phone_number"];
	if (username.length)
		[[TGClient shared] collectibleItemInfoForUsername:username completion:completion];
	else if (phone.length)
		[[TGClient shared] collectibleItemInfoForPhoneNumber:phone completion:completion];
	else
		completion(nil);
}

- (void)applyInfo:(NSDictionary *)info {
	self.fragmentUrl = nil;
	self.infoLoaded = info != nil;

	if (!info)
		return;

	self.purchaseTimestamp = [info[@"purchaseDate"] longLongValue];

	NSString *cryptoCurrency = info[@"cryptocurrency"];
	long long cryptoAmount = [info[@"cryptocurrencyAmount"] longLongValue];
	self.cryptoText = (cryptoCurrency.length && cryptoAmount > 0)
		? [NSString stringWithFormat:@"~%.4f %@", cryptoAmount / 1000000000.0, cryptoCurrency]
		: @"";

	self.fiatText = [self formattedAmount:[info[@"amount"] longLongValue]
								 currency:info[@"currency"]] ?: @"";

	NSString *url = info[@"url"];
	self.fragmentUrl = url.length ? url : nil;
}

- (BOOL)collectibleIsPhone {
	return [self.collectibleType[@"phone_number"] length] > 0;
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
