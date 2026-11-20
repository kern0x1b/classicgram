#import "TGGiftPremiumViewController.h"
#import "TGGiftPremiumListBridge.h"
#import "TGGiftPremiumFields.h"
#import "TGTableRow.h"
#import "TDError.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TGStarsService.h"
#import "TGPremiumService.h"
#import "TDLib.h"
#import "TGFriendlyError.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGStarsViewController.h"

@interface TGGiftPremiumViewController () <TGGiftPremiumListHandler>

@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) NSArray<TDPremiumGiftPaymentOption *> *options;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, copy) NSString *messageText;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL sending;
@property (nonatomic, strong) TGGiftPremiumListBridge *listBridge;

@end

@implementation TGGiftPremiumViewController

- (instancetype)initWithUserId:(int64_t)userId name:(NSString *)name {
	TGGiftPremiumListBridge *listBridge = [[TGGiftPremiumListBridge alloc] init];
	self = [super initWithBridge:listBridge];
	if (!self)
		return nil;
	_listBridge = listBridge;
	listBridge.handler = self;
	_userId = userId;
	_name = name.length ? name : TGStr_Stars_GiftCatalogue_ThisContactLowercase();
	_options = [NSArray array];
	_selectedIndex = -1;
	_messageText = @"";
	_loading = YES;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadOptions];
}

- (void)loadOptions {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService premiumGiftPaymentOptionsWithCompletion:^(TDPremiumGiftPaymentOptions *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSMutableArray<TDPremiumGiftPaymentOption *> *options = [NSMutableArray array];
		if (error == nil) {
			for (TDPremiumGiftPaymentOption *option in result.options) {
				if (option.starCount > 0)
					[options addObject:option];
			}
		}
		strongSelf.options = options;
		strongSelf.loading = NO;
		if (error != nil)
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGFriendlyErrorText(error.message, TGStr_Premium_GiftOptionsLoadFailed())
						   seconds:2
						  onCommit:nil];
		if (strongSelf.options.count)
			strongSelf.selectedIndex = 0;
		[strongSelf.listBridge reloadData];
	}];
}

#pragma mark - TGGiftPremiumListHandler

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	NSMutableArray *models = [NSMutableArray array];
	[self.options enumerateObjectsUsingBlock:^(TDPremiumGiftPaymentOption *option, NSUInteger index, BOOL *stop) {
		NSInteger months = option.monthCount;
		long long stars = option.starCount;
		[models addObject:@{
			@"identifier": [NSString stringWithFormat:@"tier.%lu", (unsigned long)index],
			@"title": TGStr_Premium_Gift_Months(months),
			@"detail": TGStr_Premium_Gift_Stars((NSInteger)stars),
			@"isSelected": @(index == (NSUInteger)self.selectedIndex),
		}];
	}];
	completion(models, nil);
}

- (void)selectModel:(NSDictionary *)model {
	NSNumber *indexNum = model[@"identifier"];
	if (!indexNum)
		return;
	NSString *indexStr = [indexNum stringValue];
	if (![indexStr hasPrefix:@"tier."])
		return;
	NSInteger index = [indexStr substringFromIndex:5].integerValue;
	self.selectedIndex = index;
	[self.listBridge reloadData];
}

- (NSString *)tierHeader {
	return self.options.count ? TGStr_Premium_GiftDurationFor(self.name) : nil;
}

- (BOOL)isLoading {
	return self.loading;
}

- (BOOL)hasOptions {
	return self.options.count != 0;
}

- (BOOL)canSend {
	return !self.sending;
}

- (NSString *)messageText {
	return self.messageText;
}

- (void)send {
	if (self.sending)
		return;
	if (self.selectedIndex < 0 || self.selectedIndex >= (NSInteger)self.options.count)
		return;
	TDPremiumGiftPaymentOption *option = self.options[(NSUInteger)self.selectedIndex];
	NSInteger months = option.monthCount;
	long long stars = option.starCount;
	NSString *priceText = TGStr_Premium_Gift_Stars((NSInteger)stars);
	NSString *text = TGStr_Gift_Send_Premium_Confirmation_Text(self.name, priceText);

	self.sending = YES;
	[self.listBridge reloadData];

	__weak typeof(self) weakSelf = self;
	[TGStarsService starBalanceWithCompletion:^(long long balance, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.sending = NO;
			[strongSelf.listBridge reloadData];
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGFriendlyErrorText(error.message, TGStr_Stars_BalanceLoadFailed())
						   seconds:2
						  onCommit:nil];
			return;
		}
		if (balance < stars) {
			strongSelf.sending = NO;
			[strongSelf.listBridge reloadData];
			[TGStarsViewController presentNotEnoughStarsAlertFromViewController:strongSelf];
			return;
		}
		void (^confirmed)(bool) = ^(bool okButtonPressed) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (!okButtonPressed) {
				innerSelf.sending = NO;
				[innerSelf.listBridge reloadData];
				return;
			}
			[innerSelf commitGiftWithMonths:months stars:stars];
		};
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:TGStr_Premium_Gift_ContactSelection_Title()
							 message:text
				   cancelButtonTitle:TGStr_Common_Cancel()
					   okButtonTitle:TGStr_MediaPicker_Send()
					 completionBlock:confirmed];
		[alert show];
	}];
}

- (void)commitGiftWithMonths:(NSInteger)months stars:(long long)stars {
	__weak typeof(self) weakSelf = self;
	void (^giftSent)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.sending = NO;
			[strongSelf.listBridge reloadData];
			NSString *failText = TGFriendlyErrorText(error.message, TGStr_Premium_GiftCouldNotBeSent());
			TGAlertView *fail = [TGAlertView alloc];
			fail = [fail initWithTitle:nil
							   message:failText
					 cancelButtonTitle:TGStr_Common_OK()
						 okButtonTitle:nil
					   completionBlock:nil];
			[fail show];
			return;
		}
		NSString *sentText = TGStr_Gift_View_Resale_Success_Title();
		[TGSnackbar showInView:strongSelf.navigationController.view text:sentText seconds:2 onCommit:nil];
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};
	[TGPremiumService giftPremiumToUserWithId:_userId
									   months:months
										stars:stars
									  message:self.messageText
								   completion:giftSent];
}

@end