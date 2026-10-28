#import "TGHistoryDerivation.h"
#import "TDLib.h"

NSArray<TDMessage *> *TGHistoryOldestFirst(NSArray<TDMessage *> *newestFirst, NSInteger limit) {
	NSArray<TDMessage *> *kept = newestFirst;
	if (limit > 0 && (NSInteger)kept.count > limit)
		kept = [kept subarrayWithRange:NSMakeRange(0, (NSUInteger)limit)];
	return [[kept reverseObjectEnumerator] allObjects];
}

NSArray<TDMessage *> *TGHistoryMergeMessages(NSArray<TDMessage *> *first, NSArray<TDMessage *> *second) {
	NSMutableArray<TDMessage *> *out = [NSMutableArray arrayWithCapacity:first.count + second.count];
	NSMutableSet<NSNumber *> *seenIds = [NSMutableSet setWithCapacity:first.count + second.count];
	for (NSArray<TDMessage *> *batch in @[ first, second ]) {
		for (TDMessage *message in batch) {
			if ([seenIds containsObject:@(message.identifier)])
				continue;
			[seenIds addObject:@(message.identifier)];
			[out addObject:message];
		}
	}
	[out sortUsingComparator:^NSComparisonResult(TDMessage *a, TDMessage *b) {
		if (a.identifier == b.identifier)
			return NSOrderedSame;
		return a.identifier > b.identifier ? NSOrderedAscending : NSOrderedDescending;
	}];
	return out;
}
