#import "TGChannelsDerivation.h"
#import "TDLib.h"

NSDictionary *TGChannelsSignatureInfo(TDSupergroup *group) {
	return @{
		@"supergroup_id" : @(group.identifier),
		@"is_channel" : @(group.isChannel),
		@"sign_messages" : @(group.signMessages),
		@"show_message_sender" : @(group.showMessageSender),
		@"has_linked_chat" : @(group.hasLinkedChat),
		@"boost_level" : @(group.boostLevel),
	};
}

NSDictionary *TGChannelsSimilarChatEntry(TDChat *chat) {
	return @{
		@"id" : @(chat.identifier),
		@"title" : chat.title,
		@"photoFileId" : @(chat.photo.small.identifier),
	};
}

NSDictionary *TGChannelsValue(NSString *key, NSString *title, TDStatisticalValue *value) {
	if (!value)
		return nil;
	return @{
		@"key" : key,
		@"title" : title,
		@"value" : @(value.value),
		@"previous" : @(value.previousValue),
		@"growth" : @(value.growthRatePercentage),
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

void TGChannelsAddValue(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalValue *value) {
	NSDictionary *v = TGChannelsValue(key, title, value);
	if (v)
		[out addObject:v];
}

void TGChannelsAddGraph(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalGraph *graph) {
	if (graph)
		[out addObject:@{@"key" : key, @"title" : title, @"graph" : graph}];
}

NSArray *TGChannelsFlattenPrepaidGiveaways(NSArray<TDPrepaidGiveaway *> *giveaways) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDPrepaidGiveaway *giveaway in giveaways) {
		NSNumber *months = @(0);
		NSNumber *stars = @(0);
		if ([giveaway.prize isKindOfClass:TDGiveawayPrizePremium.class])
			months = @(((TDGiveawayPrizePremium *)giveaway.prize).monthCount);
		if ([giveaway.prize isKindOfClass:TDGiveawayPrizeStars.class])
			stars = @(((TDGiveawayPrizeStars *)giveaway.prize).starCount);
		[out addObject:@{
			@"id" : @(giveaway.identifier),
			@"winner_count" : @(giveaway.winnerCount),
			@"boost_count" : @(giveaway.boostCount),
			@"payment_date" : @(giveaway.paymentDate),
			@"prize_months" : months,
			@"prize_stars" : stars,
		}];
	}
	return out;
}
