#import "TGFlattenHistory.h"
#import "TGFlattenValues.h"

NSArray *TGHistoryOldestFirst(NSArray *newestFirst, NSInteger limit) {
	NSArray *kept = newestFirst;
	if (limit > 0 && (NSInteger)[TGFlattenCollectionOf(kept) count] > limit)
		kept = [kept subarrayWithRange:NSMakeRange(0, (NSUInteger)limit)];
	return [[kept reverseObjectEnumerator] allObjects];
}

NSArray *TGMergeRawMessages(NSArray *first, NSArray *second) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:[TGFlattenCollectionOf(first) count] + [TGFlattenCollectionOf(second) count]];
	NSMutableSet *seenIds = [NSMutableSet setWithCapacity:[TGFlattenCollectionOf(first) count] + [TGFlattenCollectionOf(second) count]];
	for (NSArray *batch in TGFlattenCollectionOf(@[ first, second ])) {
		for (NSDictionary *m in TGFlattenCollectionOf(batch)) {
			NSNumber *mid = [m isKindOfClass:NSDictionary.class] ? TGFlattenDictOf(m)[@"id"] : nil;
			if (!mid || [seenIds containsObject:mid])
				continue;
			[seenIds addObject:mid];
			[out addObject:m];
		}
	}
	[out sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
		int64_t ia = TGFlattenLongLong(TGFlattenDictOf(a)[@"id"]), ib = TGFlattenLongLong(TGFlattenDictOf(b)[@"id"]);
		if (ia == ib)
			return NSOrderedSame;
		return ia > ib ? NSOrderedAscending : NSOrderedDescending;
	}];
	return out;
}
