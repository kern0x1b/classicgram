#import "TDLib.h"
#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFriendlyError.h"
#import "TGStarsService.h"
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

- (NSString *)priceTextForOption:(TDStarPaymentOption *)option {
	if (!option.currency.length)
		return @"";
	return [NSString stringWithFormat:@"%@ %@", option.currency,
		TGPayDecimalAmount(option.amount, option.currency)];
}

- (void)fillList:(TGStarsListViewController *)list withResult:(TDStarPaymentOptions *)result error:(TDError *)error {
	if (error != nil) {
		[list appendRow:TGStarsRow(TGFriendlyErrorText(error.message, TGStr_Stars_StarPacks_NoPacksAvailable()), nil, nil, nil)];
		return;
	}
	for (TDStarPaymentOption *option in result.options) {
		NSString *title = [self starsText:option.starCount signed:NO];
		if (option.isAdditional)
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
	[TGStarsService starGiftPaymentOptionsWithUserId:userId completion:^(TDStarPaymentOptions *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		[strongSelf fillList:strongList withResult:result error:error];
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
	[TGStarsService starPaymentOptionsWithCompletion:^(TDStarPaymentOptions *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		[strongSelf fillList:strongList withResult:result error:error];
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
