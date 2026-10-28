#import "TGChannelsDerivation.h"
#import "TDChat.h"
#import "TDChatBoostLevelFeatures.h"
#import "TDChatBoostSlot.h"
#import "TDChatPhotoInfo.h"
#import "TDFile.h"
#import "TDGiveawayPrizePremium.h"
#import "TDGiveawayPrizeStars.h"
#import "TDPrepaidGiveaway.h"
#import "TDStatisticalGraph.h"
#import "TDStatisticalGraphAsync.h"
#import "TDStatisticalGraphData.h"
#import "TDStatisticalGraphError.h"
#import "TDStatisticalValue.h"
#import "TDSupergroup.h"
#import "TGFlattenChannels.h"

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

NSArray *TGChannelsFlattenBoostSlots(NSArray<TDChatBoostSlot *> *slots, NSTimeInterval now) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDChatBoostSlot *slot in slots) {
		NSMutableDictionary *flattened = [@{
			@"slot_id" : @(slot.slotId),
			@"currently_boosted_chat_id" : @(slot.currentlyBoostedChatId),
			@"start_date" : @(slot.startDate),
			@"expiration_date" : @(slot.expirationDate),
			@"cooldown_until_date" : @(slot.cooldownUntilDate),
		} mutableCopy];
		[flattened addEntriesFromDictionary:TGChBoostSlot(slot.currentlyBoostedChatId, slot.cooldownUntilDate, now)];
		[out addObject:flattened];
	}
	return out;
}

NSDictionary *TGChannelsFlattenLevelFeatures(TDChatBoostLevelFeatures *level) {
	if (!level)
		return nil;
	return @{
		@"level" : @(level.level),
		@"story_per_day_count" : @(level.storyPerDayCount),
		@"custom_emoji_reaction_count" : @(level.customEmojiReactionCount),
		@"title_color_count" : @(level.titleColorCount),
		@"profile_accent_color_count" : @(level.profileAccentColorCount),
		@"accent_color_count" : @(level.accentColorCount),
		@"chat_theme_background_count" : @(level.chatThemeBackgroundCount),
		@"can_set_profile_background_custom_emoji" : @(level.canSetProfileBackgroundCustomEmoji),
		@"can_set_background_custom_emoji" : @(level.canSetBackgroundCustomEmoji),
		@"can_set_emoji_status" : @(level.canSetEmojiStatus),
		@"can_set_custom_background" : @(level.canSetCustomBackground),
		@"can_set_custom_emoji_sticker_set" : @(level.canSetCustomEmojiStickerSet),
		@"can_enable_automatic_translation" : @(level.canEnableAutomaticTranslation),
		@"can_recognize_speech" : @(level.canRecognizeSpeech),
	};
}
