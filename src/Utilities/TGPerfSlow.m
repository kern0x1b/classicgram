#import "TGPerfSlow.h"
#import "TGPerfLogging.h"

const NSTimeInterval TGPerfSlowThreshold = 0.020;

static NSMutableDictionary *TGPerfSlowCountsByLabel = nil;

static void TGPerfSlowRecord(NSString *label) {
	if (!TGPerfSlowCountsByLabel)
		TGPerfSlowCountsByLabel = [NSMutableDictionary dictionary];
	NSNumber *current = TGPerfSlowCountsByLabel[label];
	TGPerfSlowCountsByLabel[label] = @(current.unsignedIntegerValue + 1);
}

BOOL TGPerfSlowShouldReport(NSTimeInterval elapsed) {
	return elapsed >= TGPerfSlowThreshold;
}

NSTimeInterval TGPerfSlowBegin(void) {
	return TGPerfLogging() ? [NSDate timeIntervalSinceReferenceDate] : 0;
}

void TGPerfSlowEnd(NSString *label, NSTimeInterval started) {
	if (started <= 0)
		return;
	NSTimeInterval elapsed = [NSDate timeIntervalSinceReferenceDate] - started;
	if (!TGPerfSlowShouldReport(elapsed))
		return;
	NSString *name = label ?: @"?";
	TGPerfSlowRecord(name);
	NSLog(@"PERF slow %@ %.0f ms", name, elapsed * 1000.0);
}

NSString *TGPerfSlowBatchSummary(NSDictionary *counts) {
	NSMutableArray *parts = [NSMutableArray array];
	for (NSString *key in TGPerfSlowTop(counts, 5))
		[parts addObject:[NSString stringWithFormat:@"%@=%lu", key,
			(unsigned long)[counts[key] unsignedIntegerValue]]];
	return [parts componentsJoinedByString:@","];
}

void TGPerfSlowBatch(NSString *label, NSTimeInterval started, NSUInteger count, NSDictionary *counts) {
	if (started <= 0)
		return;
	NSTimeInterval elapsed = [NSDate timeIntervalSinceReferenceDate] - started;
	if (!TGPerfSlowShouldReport(elapsed))
		return;
	NSLog(@"PERF slow %@ %.0f ms %lu updates top=%@", label, elapsed * 1000.0,
		(unsigned long)count, TGPerfSlowBatchSummary(counts));
}

NSDictionary *TGPerfSlowCounts(void) {
	return TGPerfSlowCountsByLabel ? [TGPerfSlowCountsByLabel copy] : @{};
}

NSArray *TGPerfSlowTop(NSDictionary *counts, NSUInteger limit) {
	NSArray *keys = [counts.allKeys sortedArrayUsingComparator:^(id left, id right) {
		NSString *a = left;
		NSString *b = right;
		NSUInteger first = [counts[a] unsignedIntegerValue];
		NSUInteger second = [counts[b] unsignedIntegerValue];
		if (first != second)
			return second > first ? NSOrderedDescending : NSOrderedAscending;
		return [a compare:b];
	}];
	return [keys subarrayWithRange:NSMakeRange(0, MIN(limit, keys.count))];
}

void TGPerfSlowReset(void) {
	TGPerfSlowCountsByLabel = nil;
}
