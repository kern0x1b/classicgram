#import "TGChatHistoryMerge.h"
#import "TGMessagePresentation.h"
#import "TDLib.h"

static NSNumber *TGHistoryMessageId(TGMessagePresentation *message) {
	return @(message.message.identifier);
}

NSArray<TGMessagePresentation *> *TGHistoryWithOlderPagePrepended(NSArray<TGMessagePresentation *> *existing,
	NSArray<TGMessagePresentation *> *incoming,
	long long anchorMessageId) {
	if (![incoming isKindOfClass:[NSArray class]] || !incoming.count)
		return nil;
	NSArray<TGMessagePresentation *> *kept = [existing isKindOfClass:[NSArray class]] ? existing : @[];

	NSMutableSet *known = [NSMutableSet set];
	for (TGMessagePresentation *message in kept)
		[known addObject:TGHistoryMessageId(message)];

	NSMutableArray<TGMessagePresentation *> *older = [NSMutableArray array];
	for (TGMessagePresentation *message in incoming) {
		NSNumber *identifier = TGHistoryMessageId(message);
		if ([known containsObject:identifier])
			continue;
		if (anchorMessageId != 0 && identifier.longLongValue >= anchorMessageId)
			continue;
		[known addObject:identifier];
		[older addObject:message];
	}
	if (!older.count)
		return nil;

	[older sortUsingComparator:^NSComparisonResult(TGMessagePresentation *left, TGMessagePresentation *right) {
		long long a = TGHistoryMessageId(left).longLongValue;
		long long b = TGHistoryMessageId(right).longLongValue;
		if (a == b)
			return NSOrderedSame;
		return a < b ? NSOrderedAscending : NSOrderedDescending;
	}];
	return [older arrayByAddingObjectsFromArray:kept];
}
