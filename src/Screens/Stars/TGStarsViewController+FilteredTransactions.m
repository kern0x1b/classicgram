#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGStarsService.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
@implementation TGStarsViewController (FilteredTransactions)

- (void)loadTransactionsInto:(TGStarsListViewController *)list
					direction:(TDTransactionDirection *)direction
					   offset:(NSString *)offset {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[TGStarsService starTransactionsWithDirection:direction offset:offset limit:kStarsPageSize completion:^(TDStarTransactions *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		if (error != nil) {
			strongList.emptyText = TGStr_Stars_HistoryUnavailable();
			[strongList finishLoadingWithMore:NO];
			return;
		}
		for (TDStarTransaction *transaction in result.transactions) {
			NSString *date = [strongSelf subtitleForTransaction:transaction];
			long long stars = transaction.starAmount.starCount;
			long long starsNanos = transaction.starAmount.nanostarCount;
			NSString *amount = [strongSelf starsText:stars nanos:starsNanos signed:YES];
			NSString *subtitle = date.length
				? [NSString stringWithFormat:@"%@ · %@", amount, date]
				: amount;
			NSString *who = [strongSelf counterpartyForTransaction:transaction];
			[strongList appendRow:TGStarsRow(who, subtitle, nil, ^{
				typeof(self) innerSelf = weakSelf;
				if (innerSelf)
					[innerSelf pushTransactionDetails:transaction];
			})];
		}
		NSString *next = result.nextOffset;
		BOOL more = next.length > 0 && result.transactions.count > 0;
		if (more) {
			strongList.loadMoreBlock = ^{
				typeof(self) innerSelf = weakSelf;
				TGStarsListViewController *innerList = weakList;
				if (innerSelf && innerList)
					[innerSelf loadTransactionsInto:innerList direction:direction offset:next];
			};
		} else {
			strongList.loadMoreBlock = nil;
		}
		[strongList finishLoadingWithMore:more];
	}];
}

- (void)pushTransactionsWithDirection:(TDTransactionDirection *)direction title:(NSString *)title {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:title];
	list.loading = YES;
	list.emptyText = TGStr_Stars_FilteredTransactions_NoPayments();
	[self.navigationController pushViewController:list animated:YES];
	[self loadTransactionsInto:list direction:direction offset:@""];
}

@end
