#import "TGChannelsDerivation.h"
#import "TDLib.h"
#import "TGStatisticsGraph.h"

NSDictionary *TGChannelsSimilarChatEntry(TDChat *chat) {
	return @{
		@"id" : @(chat.identifier),
		@"title" : chat.title,
		@"photoFileId" : @(chat.photo.small.identifier),
	};
}

NSString *TGChannelsGraphJson(TDStatisticalGraph *graph) {
	if (graph.kind != TDStatisticalGraphKindStatisticalGraphData)
		return nil;
	return ((TDStatisticalGraphData *)graph).jsonData;
}

NSString *TGChannelsGraphToken(TDStatisticalGraph *graph) {
	if (graph.kind != TDStatisticalGraphKindStatisticalGraphAsync)
		return nil;
	return ((TDStatisticalGraphAsync *)graph).token;
}

NSString *TGChannelsGraphError(TDStatisticalGraph *graph) {
	if (graph.kind != TDStatisticalGraphKindStatisticalGraphError)
		return nil;
	return ((TDStatisticalGraphError *)graph).errorMessage;
}

NSArray<NSNumber *> *TGChannelsPointsFromGraphJson(NSString *json, NSUInteger maxPoints,
	NSNumber **firstX, NSNumber **lastX) {
	NSData *data = [json dataUsingEncoding:NSUTF8StringEncoding];
	if (!data.length)
		return nil;
	id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
	if (![parsed isKindOfClass:NSDictionary.class])
		return nil;
	id columns = [(NSDictionary *)parsed objectForKey:@"columns"];
	if (![columns isKindOfClass:NSArray.class])
		return nil;

	NSArray *xColumn = nil;
	NSMutableArray *dataColumns = [NSMutableArray array];
	for (NSArray *column in columns) {
		if (![column isKindOfClass:NSArray.class] || column.count < 2)
			continue;
		if ([column[0] isEqual:@"x"])
			xColumn = column;
		else
			[dataColumns addObject:column];
	}
	if (!dataColumns.count)
		return nil;

	NSUInteger length = 0;
	for (NSArray *column in dataColumns)
		length = MAX(length, column.count);
	if (length < 2)
		return nil;

	NSMutableArray *points = [NSMutableArray array];
	for (NSUInteger i = 1; i < length; i++) {
		double sum = 0;
		BOOL any = NO;
		for (NSArray *column in dataColumns) {
			if (i >= column.count)
				continue;
			id value = column[i];
			if ([value isKindOfClass:NSNumber.class]) {
				sum += [(NSNumber *)value doubleValue];
				any = YES;
			}
		}
		[points addObject:any ? @(sum) : @(0)];
	}
	if (maxPoints > 0 && points.count > maxPoints)
		[points removeObjectsInRange:NSMakeRange(0, points.count - maxPoints)];
	if (points.count < 2)
		return nil;

	if (xColumn.count >= 2) {
		NSUInteger total = xColumn.count - 1;
		NSUInteger firstIndex = total > points.count ? total - points.count + 1 : 1;
		id firstValue = xColumn[firstIndex];
		id lastValue = xColumn.lastObject;
		*firstX = [firstValue isKindOfClass:NSNumber.class] ? firstValue : nil;
		*lastX = [lastValue isKindOfClass:NSNumber.class] ? lastValue : nil;
	}
	return points;
}

void TGChannelsAddGraph(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalGraph *graph) {
	TGStatisticsGraph *descriptor = [TGStatisticsGraph graphWithKey:key title:title graph:graph];
	if (descriptor)
		[out addObject:descriptor];
}
