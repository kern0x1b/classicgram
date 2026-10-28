#import "TGOwnedSetPageMerge.h"
#import "TDLib.h"

NSArray *TGOwnedSetsWithPageAppended(NSArray *_Nullable existing, NSArray *page) {
	if (![page isKindOfClass:[NSArray class]] || !page.count)
		return nil;
	NSArray *kept = [existing isKindOfClass:[NSArray class]] ? existing : @[];

	NSMutableSet *known = [NSMutableSet set];
	for (TDStickerSetInfo *set in kept)
		[known addObject:@(set.identifier)];

	NSMutableArray *fresh = [NSMutableArray array];
	for (TDStickerSetInfo *set in page) {
		if ([known containsObject:@(set.identifier)])
			continue;
		[known addObject:@(set.identifier)];
		[fresh addObject:set];
	}
	if (!fresh.count)
		return nil;
	return [kept arrayByAddingObjectsFromArray:fresh];
}
