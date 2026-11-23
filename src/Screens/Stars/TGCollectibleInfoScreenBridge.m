#import "TGCollectibleInfoScreenBridge.h"
#import "TGCollectibleInfoContent.h"
#import "TGCollectibleInfoFields.h"
#import "TDLib.h"
#import "TGStarGiftService.h"
#import "TGFriendlyError.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TGTableScreenController.h"
#import "TGWebViewController.h"

@interface TGCollectibleInfoScreenBridge ()

@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, strong) TDCollectibleItemType *collectibleType;
@property (nonatomic, assign) BOOL infoLoaded;
@property (nonatomic, assign) long long purchaseTimestamp;
@property (nonatomic, copy) NSString *cryptoText;
@property (nonatomic, copy) NSString *fiatText;
@property (nonatomic, copy) NSString *fragmentUrl;

- (void)applyInfo:(TDCollectibleItemInfo *)info;
- (BOOL)collectibleIsPhone;

@end

@implementation TGCollectibleInfoScreenBridge

- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title {
	self = [super init];
	if (self) {
		_collectibleType = type;
		_screenTitle = [title copy];
	}
	return self;
}

- (TGCollectibleInfoContent *)content {
	return [[TGCollectibleInfoContent alloc] init];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGStarGiftService collectibleItemInfoWithType:self.collectibleType completion:^(TDCollectibleItemInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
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
		if (completion)
			completion(nil);
	}];
}

- (void)applyInfo:(TDCollectibleItemInfo *)info {
	self.fragmentUrl = nil;
	self.infoLoaded = info != nil;

	if (!info)
		return;

	self.purchaseTimestamp = info.purchaseDate;
	self.cryptoText = TGCollectibleInfoCryptoText(info.cryptocurrency, info.cryptocurrencyAmount);
	self.fiatText = TGCollectibleInfoFiatText(info.amount, info.currency);
	self.fragmentUrl = TGCollectibleInfoFragmentUrl(info.url);
}

- (BOOL)collectibleIsPhone {
	return [self.collectibleType isKindOfClass:TDCollectibleItemTypePhoneNumber.class];
}

- (BOOL)hasPhoneInfo {
	return TGCollectibleInfoPhoneVisible(self.infoLoaded, [self collectibleIsPhone]);
}

- (BOOL)hasUsernameInfo {
	return TGCollectibleInfoUsernameVisible(self.infoLoaded, [self collectibleIsPhone]);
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
