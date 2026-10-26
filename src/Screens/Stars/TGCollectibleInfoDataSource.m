#import "TGCollectibleInfoDataSource.h"
#import "TGClient+Collectibles.h"
#import "TGFlattenPayments.h"
#import "TGLocalization.h"
#import "TGTableScreenController.h"
#import "TGWebViewController.h"

@interface TGCollectibleInfoDataSource ()
@property (nonatomic, copy) NSDictionary *collectibleType;
@property (nonatomic, copy, readwrite) NSString *infoSentence;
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

- (NSString *)formattedDate:(long long)timestamp {
	if (timestamp <= 0)
		return nil;
	return [NSDateFormatter localizedStringFromDate:
			[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]
										  dateStyle:NSDateFormatterMediumStyle
										  timeStyle:NSDateFormatterNoStyle];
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
	self.infoSentence = nil;

	if (!info)
		return;

	NSString *subject = self.screenTitle ?: @"";
	NSString *storeName = TGL(@"CollectibleItemInfo.StoreName", @"Fragment");
	NSString *dateText = [self formattedDate:[info[@"purchaseDate"] longLongValue]] ?: @"";

	NSString *cryptoCurrency = info[@"cryptocurrency"];
	long long cryptoAmount = [info[@"cryptocurrencyAmount"] longLongValue];
	NSString *cryptoText = (cryptoCurrency.length && cryptoAmount > 0)
		? [NSString stringWithFormat:@"~%.4f %@", cryptoAmount / 1000000000.0, cryptoCurrency]
		: @"";

	NSString *fiatText = [self formattedAmount:[info[@"amount"] longLongValue]
									  currency:info[@"currency"]] ?: @"";

	BOOL isPhone = [self.collectibleType[@"phone_number"] length] > 0;
	NSString *template = isPhone
		? TGL(@"CollectibleItemInfo.PhoneText",
			@"The phone number %1$@ was acquired on %2$@ on %3$@ for %4$@ (%5$@).")
		: TGL(@"CollectibleItemInfo.UsernameText",
			@"The username %1$@ was acquired on %2$@ on %3$@ for %4$@ (%5$@).");
	self.infoSentence = [NSString stringWithFormat:template, subject, storeName, dateText, cryptoText, fiatText];

	NSString *url = info[@"url"];
	self.fragmentUrl = url.length ? url : nil;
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
