#import "TGFlattenChannels.h"
#import "TGFlattenValues.h"

NSDictionary *TGChBoostSlot(long long currentlyBoostedChatId, long long cooldownUntilDate, NSTimeInterval now) {
	BOOL isFree = currentlyBoostedChatId == 0;
	BOOL isAvailable = (double)cooldownUntilDate <= now;
	return @{
		@"is_free" : @(isFree),
		@"is_available" : @(isAvailable),
		@"is_reassignable" : @(!isFree && isAvailable),
	};
}

NSDictionary *TGChPointsFromGraphJson(NSString *json, NSUInteger maxPoints) {
	NSData *data = [json dataUsingEncoding:NSUTF8StringEncoding];
	if (!TGFlattenLength(data))
		return nil;
	id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
	if (![parsed isKindOfClass:[NSDictionary class]])
		return nil;
	id columns = [(NSDictionary *)parsed objectForKey:@"columns"];
	if (![columns isKindOfClass:[NSArray class]])
		return nil;

	NSArray *xColumn = nil;
	NSMutableArray *dataColumns = [NSMutableArray array];
	for (id column in TGFlattenCollectionOf(columns)) {
		if (![column isKindOfClass:[NSArray class]] || [(NSArray *)column count] < 2)
			continue;
		NSString *key = [[(NSArray *)column objectAtIndex:0] isKindOfClass:[NSString class]]
			? [(NSArray *)column objectAtIndex:0]
			: nil;
		if ([TGFlattenStringOf(key) isEqualToString:@"x"])
			xColumn = column;
		else
			[dataColumns addObject:column];
	}
	if (![TGFlattenCollectionOf(dataColumns) count])
		return nil;

	NSUInteger length = 0;
	for (NSArray *column in TGFlattenCollectionOf(dataColumns))
		length = MAX(length, [TGFlattenCollectionOf(column) count]);
	if (length < 2)
		return nil;

	NSMutableArray *points = [NSMutableArray array];
	for (NSUInteger i = 1; i < length; i++) {
		double sum = 0;
		BOOL any = NO;
		for (NSArray *column in TGFlattenCollectionOf(dataColumns)) {
			if (i >= [TGFlattenCollectionOf(column) count])
				continue;
			id value = column[i];
			if ([value isKindOfClass:[NSNumber class]]) {
				sum += TGFlattenDouble((NSNumber *)value);
				any = YES;
			}
		}
		[points addObject:any ? @(sum) : @(0)];
	}
	if (maxPoints > 0 && [TGFlattenCollectionOf(points) count] > maxPoints)
		[points removeObjectsInRange:NSMakeRange(0, [TGFlattenCollectionOf(points) count] - maxPoints)];
	if ([TGFlattenCollectionOf(points) count] < 2)
		return nil;

	NSNumber *firstX = nil;
	NSNumber *lastX = nil;
	if ([TGFlattenCollectionOf(xColumn) count] >= 2) {
		NSUInteger total = [TGFlattenCollectionOf(xColumn) count] - 1;
		NSUInteger firstIndex = total > [TGFlattenCollectionOf(points) count] ? total - [TGFlattenCollectionOf(points) count] + 1 : 1;
		id firstValue = xColumn[firstIndex];
		id lastValue = xColumn.lastObject;
		firstX = [firstValue isKindOfClass:[NSNumber class]] ? firstValue : nil;
		lastX = [lastValue isKindOfClass:[NSNumber class]] ? lastValue : nil;
	}

	return @{
		@"points" : points,
		@"firstX" : firstX ?: [NSNull null],
		@"lastX" : lastX ?: [NSNull null],
		@"seriesCount" : @([TGFlattenCollectionOf(dataColumns) count]),
	};
}
