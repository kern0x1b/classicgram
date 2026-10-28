#import "TGPaidReactors.h"
#import "TGReactionModels.h"

NSArray *TGPaidReactorsRanked(NSArray *reactors) {
	if (![reactors isKindOfClass:NSArray.class])
		return @[];

	NSMutableArray *usable = [NSMutableArray array];
	for (TGReactionReactor *reactor in reactors) {
		if (![reactor isKindOfClass:TGReactionReactor.class] || reactor.stars <= 0)
			continue;
		[usable addObject:reactor];
	}

	[usable sortUsingComparator:^NSComparisonResult(TGReactionReactor *left, TGReactionReactor *right) {
		if (left.stars != right.stars)
			return left.stars > right.stars ? NSOrderedAscending : NSOrderedDescending;
		if (left.isAnonymous != right.isAnonymous)
			return left.isAnonymous ? NSOrderedDescending : NSOrderedAscending;
		return [left.name localizedCaseInsensitiveCompare:right.name];
	}];
	return [usable copy];
}

NSInteger TGPaidReactorsTotalStars(NSArray *reactors) {
	if (![reactors isKindOfClass:NSArray.class])
		return 0;
	NSInteger total = 0;
	for (TGReactionReactor *reactor in reactors) {
		if ([reactor isKindOfClass:TGReactionReactor.class] && reactor.stars > 0)
			total += reactor.stars;
	}
	return total;
}

NSString *TGPaidReactorsStarText(NSInteger stars) {
	if (stars <= 0)
		return @"";
	return [NSString stringWithFormat:@"%d ⭐", (int)stars];
}
