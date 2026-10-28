#import "tg_channels_derivation_tests.h"
#import <Foundation/Foundation.h>
#import "TGChannelsDerivation.h"
#import "TDChat.h"
#import "TDChatPhotoInfo.h"
#import "TDFile.h"
#import "TDChats.h"
#import "TDChatStatistics.h"
#import "TDStatisticalGraph.h"
#import "TDStatisticalGraphError.h"
#import "TDChatBoostLink.h"
#import "TDChatBoostLinkInfo.h"
#import "TDChatBoostSlots.h"
#import "TDChatBoostLevelFeatures.h"
#import "TDSupergroup.h"

TGTestOutcome TGChannelsDerivationTestDecodesChatStatisticsKindFromWire(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatStatistics *channel = [TDChatStatistics objectWithJSON:@{@"@type" : @"chatStatisticsChannel"}];
	TGTestExpectEqualInteger(&outcome, channel.kind, TDChatStatisticsKindChatStatisticsChannel,
			"a channel statistics payload must decode to the channel kind");

	TDChatStatistics *supergroup = [TDChatStatistics objectWithJSON:@{@"@type" : @"chatStatisticsSupergroup"}];
	TGTestExpectEqualInteger(&outcome, supergroup.kind, TDChatStatisticsKindChatStatisticsSupergroup,
			"a supergroup statistics payload must decode to the supergroup kind");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestDecodesStatisticalGraphErrorMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStatisticalGraph *graph = [TDStatisticalGraph objectWithJSON:@{
		@"@type" : @"statisticalGraphError",
		@"error_message" : @"Graph is too old",
	}];
	TGTestExpectEqualInteger(&outcome, graph.kind, TDStatisticalGraphKindStatisticalGraphError,
			"a statistical graph error must decode to the error kind");
	TGTestExpectTrue(&outcome,
			[((TDStatisticalGraphError *)graph).errorMessage isEqualToString:@"Graph is too old"],
			"the error message must be read from error_message");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestDecodesChatsIdsAndTotal(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChats *chats = [TDChats objectWithJSON:@{
		@"@type" : @"chats",
		@"total_count" : @7,
		@"chat_ids" : @[ @-100, @-200 ],
	}];
	TGTestExpectEqualInteger(&outcome, chats.totalCount, 7, "the total count must be read as an int32");
	TGTestExpectEqualInteger(&outcome, chats.chatIds.count, 2, "every chat identifier must be decoded");
	TGTestExpectEqualLongLong(&outcome, [chats.chatIds.firstObject longLongValue], -100,
			"the first chat identifier must keep its sign");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestDecodesBoostLinkAndLinkInfo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatBoostLink *link = [TDChatBoostLink objectWithJSON:@{
		@"@type" : @"chatBoostLink",
		@"link" : @"https://t.me/boost/example",
		@"is_public" : @NO,
	}];
	TGTestExpectTrue(&outcome, [link.link isEqualToString:@"https://t.me/boost/example"],
			"the boost link must be read from link");
	TGTestExpectEqualInteger(&outcome, link.isPublic, NO, "a private boost link must read as not public");

	TDChatBoostLinkInfo *info = [TDChatBoostLinkInfo objectWithJSON:@{
		@"@type" : @"chatBoostLinkInfo",
		@"is_public" : @YES,
		@"chat_id" : @-100123,
	}];
	TGTestExpectEqualInteger(&outcome, info.isPublic, YES, "the link info must read is_public");
	TGTestExpectEqualLongLong(&outcome, info.chatId, -100123, "the link info must read chat_id as int64");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestSignatureInfoReadsSupergroupFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSupergroup *group = [TDSupergroup objectWithJSON:@{
		@"@type" : @"supergroup",
		@"id" : @55,
		@"boost_level" : @2,
		@"has_linked_chat" : @YES,
		@"sign_messages" : @YES,
		@"show_message_sender" : @NO,
		@"is_channel" : @YES,
	}];
	NSDictionary *info = TGChannelsSignatureInfo(group);

	TGTestExpectEqualLongLong(&outcome, [info[@"supergroup_id"] longLongValue], 55,
			"the signature info must carry the supergroup identifier");
	TGTestExpectEqualInteger(&outcome, [info[@"is_channel"] boolValue], YES, "is_channel must be carried over");
	TGTestExpectEqualInteger(&outcome, [info[@"sign_messages"] boolValue], YES, "sign_messages must be carried over");
	TGTestExpectEqualInteger(&outcome, [info[@"show_message_sender"] boolValue], NO,
			"show_message_sender must stay off when unset");
	TGTestExpectEqualInteger(&outcome, [info[@"has_linked_chat"] boolValue], YES, "has_linked_chat must be carried over");
	TGTestExpectEqualInteger(&outcome, [info[@"boost_level"] integerValue], 2, "boost_level must be carried over");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestSimilarChatEntryReadsIdentifierTitleAndPhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:@{
		@"@type" : @"chat",
		@"id" : @(-1001),
		@"title" : @"Daily News",
		@"photo" : @{
			@"@type" : @"chatPhotoInfo",
			@"small" : @{@"@type" : @"file", @"id" : @812},
		},
	}];
	NSDictionary *entry = TGChannelsSimilarChatEntry(chat);

	TGTestExpectEqualLongLong(&outcome, [entry[@"id"] longLongValue], -1001, "the entry must carry the chat identifier");
	TGTestExpectTrue(&outcome, [entry[@"title"] isEqualToString:@"Daily News"], "the entry must carry the title");
	TGTestExpectEqualInteger(&outcome, [entry[@"photoFileId"] integerValue], 812,
			"the entry must carry the small photo file identifier");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestSimilarChatEntryWithoutPhotoHasZeroFileId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:@{
		@"@type" : @"chat",
		@"id" : @(-1002),
		@"title" : @"No Photo",
	}];
	NSDictionary *entry = TGChannelsSimilarChatEntry(chat);

	TGTestExpectEqualInteger(&outcome, [entry[@"photoFileId"] integerValue], 0,
			"a chat without a photo must report the zero file identifier the consumers check for");
	TGTestExpectTrue(&outcome, [entry[@"title"] isEqualToString:@"No Photo"], "the title must still be carried");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestBoostSlotsCategorizeByBoostAndCooldown(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatBoostSlots *slots = [TDChatBoostSlots objectWithJSON:@{
		@"@type" : @"chatBoostSlots",
		@"slots" : @[
			@{@"@type" : @"chatBoostSlot", @"slot_id" : @1, @"currently_boosted_chat_id" : @0,
				@"start_date" : @10, @"expiration_date" : @20, @"cooldown_until_date" : @0},
			@{@"@type" : @"chatBoostSlot", @"slot_id" : @2, @"currently_boosted_chat_id" : @-1005,
				@"start_date" : @11, @"expiration_date" : @21, @"cooldown_until_date" : @5000},
			@{@"@type" : @"chatBoostSlot", @"slot_id" : @3, @"currently_boosted_chat_id" : @-1005,
				@"start_date" : @12, @"expiration_date" : @22, @"cooldown_until_date" : @500},
		],
	}];
	NSArray *flattened = TGChannelsFlattenBoostSlots(slots.rawJSON, 1000);
	TGTestExpectEqualInteger(&outcome, flattened.count, 3, "every well-formed slot must be flattened");

	NSDictionary *free = flattened[0];
	TGTestExpectEqualInteger(&outcome, [free[@"slot_id"] integerValue], 1, "the slot identifier must be carried");
	TGTestExpectEqualInteger(&outcome, [free[@"is_free"] boolValue], YES, "a slot boosting nothing must be free");
	TGTestExpectEqualInteger(&outcome, [free[@"is_available"] boolValue], YES, "a slot with no cooldown must be available");
	TGTestExpectEqualInteger(&outcome, [free[@"is_reassignable"] boolValue], NO, "a free slot is not reassignable");

	NSDictionary *cooling = flattened[1];
	TGTestExpectEqualInteger(&outcome, [cooling[@"is_free"] boolValue], NO, "a slot boosting a chat is not free");
	TGTestExpectEqualInteger(&outcome, [cooling[@"is_available"] boolValue], NO,
			"a slot whose cooldown runs past now must not be available");
	TGTestExpectEqualInteger(&outcome, [cooling[@"is_reassignable"] boolValue], NO,
			"a slot in cooldown must not be reassignable");

	NSDictionary *reassignable = flattened[2];
	TGTestExpectEqualLongLong(&outcome, [reassignable[@"currently_boosted_chat_id"] longLongValue], -1005,
			"the boosted chat identifier must be carried");
	TGTestExpectEqualInteger(&outcome, [reassignable[@"is_reassignable"] boolValue], YES,
			"a boosting slot whose cooldown has ended must be reassignable");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestPrepaidGiveawaysSkipNonDictionaryEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *giveaways = TGChannelsFlattenPrepaidGiveaways(@{
		@"prepaid_giveaways" : @[
			@{
				@"id" : @7,
				@"winner_count" : @3,
				@"boost_count" : @5,
				@"payment_date" : @100,
				@"prize" : @{@"month_count" : @3, @"star_count" : @0},
			},
			@"not a giveaway",
		],
	});
	TGTestExpectEqualInteger(&outcome, giveaways.count, 1, "a non-dictionary entry must be skipped");

	NSDictionary *giveaway = giveaways.firstObject;
	TGTestExpectEqualLongLong(&outcome, [giveaway[@"id"] longLongValue], 7, "the giveaway identifier must be carried");
	TGTestExpectEqualInteger(&outcome, [giveaway[@"winner_count"] integerValue], 3, "winner_count must be carried");
	TGTestExpectEqualInteger(&outcome, [giveaway[@"boost_count"] integerValue], 5, "boost_count must be carried");
	TGTestExpectEqualInteger(&outcome, [giveaway[@"prize_months"] integerValue], 3, "the month prize must be read from the prize");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestLevelFeaturesReadIntegersAndRejectNonDictionary(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatBoostLevelFeatures *features = [TDChatBoostLevelFeatures objectWithJSON:@{
		@"@type" : @"chatBoostLevelFeatures",
		@"level" : @2,
		@"story_per_day_count" : @3,
		@"can_set_emoji_status" : @YES,
		@"can_recognize_speech" : @NO,
	}];
	NSDictionary *flat = TGChannelsFlattenLevelFeatures(features.rawJSON);

	TGTestExpectEqualInteger(&outcome, [flat[@"level"] integerValue], 2, "the level must be read as an int32");
	TGTestExpectEqualInteger(&outcome, [flat[@"story_per_day_count"] integerValue], 3, "story_per_day_count must be read");
	TGTestExpectEqualInteger(&outcome, [flat[@"can_set_emoji_status"] boolValue], YES,
			"a boolean feature must keep its value");
	TGTestExpectTrue(&outcome, TGChannelsFlattenLevelFeatures(@"not a dictionary") == nil,
			"a non-dictionary level must produce no features");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestReadersRejectWrongWireTypes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGChannelsArray(@{}) == nil, "an array reader must reject a dictionary");
	TGTestExpectTrue(&outcome, TGChannelsDict(@[]) == nil, "a dictionary reader must reject an array");
	TGTestExpectEqualInteger(&outcome, TGChannelsNumber(@"12").integerValue, 0,
			"a number reader must fall back to zero for a string");
	TGTestExpectTrue(&outcome, [TGChannelsString(@5) isEqualToString:@""],
			"a string reader must fall back to the empty string for a number");
	TGTestExpectEqualInteger(&outcome, TGChannelsNumber(@9).integerValue, 9, "a number reader must keep a number");

	return outcome;
}
