#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Payments.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPaymentsDerivation.h"
@implementation TGStarsViewController (StarPacks)

+ (void)presentNotEnoughStarsAlertFromViewController:(UIViewController *)presenter {
	__weak UIViewController *weakPresenter = presenter;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_Stars_Intro_Title()
						 message:TGStr_Stars_NotEnoughStars()
			   cancelButtonTitle:TGStr_Common_Cancel()
				   okButtonTitle:TGStr_Stars_Purchase_GetStars()
				 completionBlock:^(bool okButtonPressed) {
					 UIViewController *strongPresenter = weakPresenter;
					 UINavigationController *nav = strongPresenter.navigationController;
					 if (!okButtonPressed || !nav)
						 return;
					 TGStarsViewController *host = [[TGStarsViewController alloc] init];
					 host.opensStarPacks = YES;
					 [nav pushViewController:host animated:YES];
				 }];
	[alert show];
}

- (NSString *)priceTextForOption:(NSDictionary *)option {
	NSString *currency = option[@"currency"];
	if (![currency isKindOfClass:[NSString class]] || !currency.length)
		return @"";
	return [NSString stringWithFormat:@"%@ %@", currency,
		TGPayDecimalAmount([option[@"amount"] longLongValue], currency)];
}

- (void)fillList:(TGStarsListViewController *)list withOptions:(NSArray *)options {
	if (![options isKindOfClass:[NSArray class]])
		return;
	for (NSDictionary *option in options) {
		if (![option isKindOfClass:[NSDictionary class]])
			continue;
		NSString *title = [self starsText:[option[@"stars"] longLongValue] signed:NO];
		if ([option[@"isAdditional"] boolValue])
			title = [NSString stringWithFormat:@"%@ %@", title, TGStr_Stars_StarPacks_ExtraSuffix()];
		[list appendRow:TGStarsRow(title, nil, [self priceTextForOption:option], nil)];
	}
}

- (void)pushStarPacksForUser:(int64_t)userId name:(NSString *)name {
	TGStarsListViewController *list = [[TGStarsListViewController alloc]
		initWithTitle:name.length ? name : TGStr_Stars_Purchase_GiftStars()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_StarPacks_NoPacksAvailable();
	list.comment = TGStr_Stars_StarPacks_ThesePacksMayBeBoughtAsGift();
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[self.navigationController pushViewController:list animated:YES];
	TGClient *client = [TGClient shared];
	[client starGiftPaymentOptionsForUser:userId
							   completion:^(NSArray *options) {
								   typeof(self) strongSelf = weakSelf;
								   TGStarsListViewController *strongList = weakList;
								   if (!strongSelf || !strongList)
									   return;
								   [strongSelf fillList:strongList withOptions:options];
								   [strongList finishLoadingWithMore:NO];
							   }];
}

- (void)pushStarPacks {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:TGStr_Stars_Purchase_GetStars()];
	list.loading = YES;
	list.emptyText = TGStr_Stars_StarPacks_NoPacksAvailable();
	list.comment = TGStr_Stars_StarPacks_PricesShownInSmallestUnit();
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[self.navigationController pushViewController:list animated:YES];
	[[TGClient shared] starPaymentOptionsWithCompletion:^(NSArray *options) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		[strongSelf fillList:strongList withOptions:options];
		[strongList appendRow:TGStarsRow(TGStr_Stars_StarPacks_PacksForAContact(), nil, nil, ^{
			typeof(self) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			[innerSelf pickUserWithTitle:TGStr_Stars_Purchase_GiftStars()
								 handler:^(int64_t userId, NSString *name) {
									 typeof(self) pickSelf = weakSelf;
									 if (pickSelf)
										 [pickSelf pushStarPacksForUser:userId name:name];
								 }];
		})];
		[strongList finishLoadingWithMore:NO];
	}];
}

@end
