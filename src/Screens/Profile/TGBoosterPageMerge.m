#import "TGBoosterPageMerge.h"
#import "TGBoost.h"

NSArray<TGBoost *> *TGBoostersWithPageAppended(NSArray<TGBoost *> *existing, NSArray<TGBoost *> *page) {
	if (!page.count)
		return nil;
	NSArray<TGBoost *> *kept = existing ?: @[];

	NSMutableSet<NSString *> *known = [NSMutableSet set];
	for (TGBoost *booster in kept)
		if (booster.identifier.length)
			[known addObject:booster.identifier];

	NSMutableArray<TGBoost *> *fresh = [NSMutableArray array];
	for (TGBoost *booster in page) {
		NSString *key = booster.identifier;
		if (key.length) {
			if ([known containsObject:key])
				continue;
			[known addObject:booster.identifier];
		}
		[fresh addObject:booster];
	}
	if (!fresh.count)
		return nil;
	return [kept arrayByAddingObjectsFromArray:fresh];
}
