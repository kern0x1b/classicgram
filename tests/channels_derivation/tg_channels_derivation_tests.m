#import "tg_channels_derivation_tests.h"
#import "TDFixtures.h"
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
#import "TDChatBoostStatus.h"
#import "TDChatBoostSlots.h"
#import "TDChatBoostLevelFeatures.h"
#import "TDSupergroup.h"

TGTestOutcome TGChannelsDerivationTestDecodesChatStatisticsKindFromWire(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatStatistics *channel = [TDChatStatistics objectWithJSON:TDFixtureJSON(@"chatStatisticsChannel", @{})];
	TGTestExpectEqualInteger(&outcome, channel.kind, TDChatStatisticsKindChatStatisticsChannel,
			"a channel statistics payload must decode to the channel kind");

	TDChatStatistics *supergroup = [TDChatStatistics objectWithJSON:TDFixtureJSON(@"chatStatisticsSupergroup", @{})];
	TGTestExpectEqualInteger(&outcome, supergroup.kind, TDChatStatisticsKindChatStatisticsSupergroup,
			"a supergroup statistics payload must decode to the supergroup kind");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestDecodesStatisticalGraphErrorMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStatisticalGraph *graph = [TDStatisticalGraph objectWithJSON:TDFixtureJSON(@"statisticalGraphError", @{
		@"error_message" : @"Graph is too old",
	})];
	TGTestExpectEqualInteger(&outcome, graph.kind, TDStatisticalGraphKindStatisticalGraphError,
			"a statistical graph error must decode to the error kind");
	TGTestExpectTrue(&outcome,
			[((TDStatisticalGraphError *)graph).errorMessage isEqualToString:@"Graph is too old"],
			"the error message must be read from error_message");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestDecodesChatsIdsAndTotal(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChats *chats = [TDChats objectWithJSON:TDFixtureJSON(@"chats", @{
		@"total_count" : @7,
		@"chat_ids" : @[ @-100, @-200 ],
	})];
	TGTestExpectEqualInteger(&outcome, chats.totalCount, 7, "the total count must be read as an int32");
	TGTestExpectEqualInteger(&outcome, chats.chatIds.count, 2, "every chat identifier must be decoded");
	TGTestExpectEqualLongLong(&outcome, [chats.chatIds.firstObject longLongValue], -100,
			"the first chat identifier must keep its sign");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestDecodesBoostLinkAndLinkInfo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatBoostLink *link = [TDChatBoostLink objectWithJSON:TDFixtureJSON(@"chatBoostLink", @{
		@"link" : @"https://t.me/boost/example",
		@"is_public" : @NO,
	})];
	TGTestExpectTrue(&outcome, [link.link isEqualToString:@"https://t.me/boost/example"],
			"the boost link must be read from link");
	TGTestExpectEqualInteger(&outcome, link.isPublic, NO, "a private boost link must read as not public");

	TDChatBoostLinkInfo *info = [TDChatBoostLinkInfo objectWithJSON:TDFixtureJSON(@"chatBoostLinkInfo", @{
		@"is_public" : @YES,
		@"chat_id" : @-100123,
	})];
	TGTestExpectEqualInteger(&outcome, info.isPublic, YES, "the link info must read is_public");
	TGTestExpectEqualLongLong(&outcome, info.chatId, -100123, "the link info must read chat_id as int64");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestSignatureInfoReadsSupergroupFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSupergroup *group = [TDSupergroup objectWithJSON:TDFixtureJSON(@"supergroup", @{
		@"id" : @55,
		@"boost_level" : @2,
		@"has_linked_chat" : @YES,
		@"sign_messages" : @YES,
		@"show_message_sender" : @NO,
		@"is_channel" : @YES,
	})];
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

	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"id" : @(-1001),
		@"title" : @"Daily News",
		@"photo" : TDFixtureJSON(@"chatPhotoInfo", @{
			@"small" : TDFixtureJSON(@"file", @{ @"id" : @812}),
		}),
	})];
	NSDictionary *entry = TGChannelsSimilarChatEntry(chat);

	TGTestExpectEqualLongLong(&outcome, [entry[@"id"] longLongValue], -1001, "the entry must carry the chat identifier");
	TGTestExpectTrue(&outcome, [entry[@"title"] isEqualToString:@"Daily News"], "the entry must carry the title");
	TGTestExpectEqualInteger(&outcome, [entry[@"photoFileId"] integerValue], 812,
			"the entry must carry the small photo file identifier");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestSimilarChatEntryWithoutPhotoHasZeroFileId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"id" : @(-1002),
		@"title" : @"No Photo",
	})];
	NSDictionary *entry = TGChannelsSimilarChatEntry(chat);

	TGTestExpectEqualInteger(&outcome, [entry[@"photoFileId"] integerValue], 0,
			"a chat without a photo must report the zero file identifier the consumers check for");
	TGTestExpectTrue(&outcome, [entry[@"title"] isEqualToString:@"No Photo"], "the title must still be carried");

	return outcome;
}

TGTestOutcome TGChannelsDerivationTestPrepaidGiveawaysSkipNonDictionaryEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatBoostStatus *status = [TDChatBoostStatus objectWithJSON:TDFixtureJSON(@"chatBoostStatus", @{
		@"prepaid_giveaways" : @[
			TDFixtureJSON(@"prepaidGiveaway", @{
				@"id" : @7,
				@"winner_count" : @3,
				@"boost_count" : @5,
				@"payment_date" : @100,
				@"prize" : TDFixtureJSON(@"giveawayPrizePremium", @{ @"month_count" : @3}),
			}),
			@"not a giveaway",
		],
	})];
	NSArray *giveaways = TGChannelsFlattenPrepaidGiveaways(status.prepaidGiveaways);
	TGTestExpectEqualInteger(&outcome, giveaways.count, 1, "a non-dictionary entry must be skipped");

	NSDictionary *giveaway = giveaways.firstObject;
	TGTestExpectEqualLongLong(&outcome, [giveaway[@"id"] longLongValue], 7, "the giveaway identifier must be carried");
	TGTestExpectEqualInteger(&outcome, [giveaway[@"winner_count"] integerValue], 3, "winner_count must be carried");
	TGTestExpectEqualInteger(&outcome, [giveaway[@"boost_count"] integerValue], 5, "boost_count must be carried");
	TGTestExpectEqualInteger(&outcome, [giveaway[@"prize_months"] integerValue], 3, "the month prize must be read from the prize");

	return outcome;
}
