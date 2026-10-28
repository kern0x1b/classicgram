#import "TGChannelsDerivation.h"
#import "TDChat.h"
#import "TDChatPhotoInfo.h"
#import "TDFile.h"
#import "TDSupergroup.h"
#import "TGFlattenChannels.h"

NSNumber *TGChannelsNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : @(0);
}

NSString *TGChannelsString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

NSArray *TGChannelsArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

NSDictionary *TGChannelsDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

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

NSArray *TGChannelsFlattenPrepaidGiveaways(NSDictionary *result) {
	NSMutableArray *out = [NSMutableArray array];
	for (id raw in TGChannelsArray(result[@"prepaid_giveaways"]) ?: @[]) {
		NSDictionary *giveaway = TGChannelsDict(raw);
		if (!giveaway)
			continue;
		NSDictionary *prize = TGChannelsDict(giveaway[@"prize"]);
		[out addObject:@{
			@"id" : TGChannelsNumber(giveaway[@"id"]),
			@"winner_count" : TGChannelsNumber(giveaway[@"winner_count"]),
			@"boost_count" : TGChannelsNumber(giveaway[@"boost_count"]),
			@"payment_date" : TGChannelsNumber(giveaway[@"payment_date"]),
			@"prize_months" : TGChannelsNumber(prize[@"month_count"]),
			@"prize_stars" : TGChannelsNumber(prize[@"star_count"]),
		}];
	}
	return out;
}

NSArray *TGChannelsFlattenBoostSlots(NSDictionary *result, NSTimeInterval now) {
	NSMutableArray *out = [NSMutableArray array];
	for (id raw in TGChannelsArray(result[@"slots"]) ?: @[]) {
		NSDictionary *slot = TGChannelsDict(raw);
		if (!slot)
			continue;
		NSNumber *boostedChatId = TGChannelsNumber(slot[@"currently_boosted_chat_id"]);
		NSNumber *cooldown = TGChannelsNumber(slot[@"cooldown_until_date"]);
		NSDictionary *categorized = TGChBoostSlot([boostedChatId longLongValue], [cooldown longLongValue], now);
		NSMutableDictionary *flattened = [@{
			@"slot_id" : TGChannelsNumber(slot[@"slot_id"]),
			@"currently_boosted_chat_id" : boostedChatId,
			@"start_date" : TGChannelsNumber(slot[@"start_date"]),
			@"expiration_date" : TGChannelsNumber(slot[@"expiration_date"]),
			@"cooldown_until_date" : cooldown,
		} mutableCopy];
		[flattened addEntriesFromDictionary:categorized];
		[out addObject:flattened];
	}
	return out;
}

NSDictionary *TGChannelsFlattenLevelFeatures(id level) {
	if (![level isKindOfClass:NSDictionary.class])
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	NSArray *keys = @[ @"level", @"story_per_day_count", @"custom_emoji_reaction_count",
		@"title_color_count", @"profile_accent_color_count",
		@"accent_color_count", @"chat_theme_background_count",
		@"can_set_profile_background_custom_emoji",
		@"can_set_background_custom_emoji", @"can_set_emoji_status",
		@"can_set_custom_background", @"can_set_custom_emoji_sticker_set",
		@"can_enable_automatic_translation", @"can_recognize_speech" ];
	for (NSString *key in keys)
		out[key] = TGChannelsNumber(level[key]);
	return out;
}
