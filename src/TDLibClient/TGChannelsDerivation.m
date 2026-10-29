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

NSDictionary *TGChannelsGraph(NSString *key, NSString *title, TDStatisticalGraph *graph) {
	if (!graph)
		return nil;
	if (graph.kind == TDStatisticalGraphKindStatisticalGraphData) {
		TDStatisticalGraphData *data = (TDStatisticalGraphData *)graph;
		return @{
			@"key" : key,
			@"title" : title,
			@"json" : data.jsonData ?: @"",
			@"zoom_token" : data.zoomToken ?: @"",
		};
	}
	if (graph.kind == TDStatisticalGraphKindStatisticalGraphAsync) {
		return @{
			@"key" : key,
			@"title" : title,
			@"token" : ((TDStatisticalGraphAsync *)graph).token ?: @"",
		};
	}
	if (graph.kind == TDStatisticalGraphKindStatisticalGraphError) {
		return @{
			@"key" : key,
			@"title" : title,
			@"error" : ((TDStatisticalGraphError *)graph).errorMessage ?: @"",
		};
	}
	return nil;
}

void TGChannelsAddValue(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalValue *value) {
	NSDictionary *v = TGChannelsValue(key, title, value);
	if (v)
		[out addObject:v];
}

void TGChannelsAddGraph(NSMutableArray *out, NSString *key, NSString *title, TDStatisticalGraph *graph) {
	NSDictionary *g = TGChannelsGraph(key, title, graph);
	if (g)
		[out addObject:g];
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
