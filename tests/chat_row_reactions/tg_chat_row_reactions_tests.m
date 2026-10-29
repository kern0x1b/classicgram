#import "tg_chat_row_reactions_tests.h"
#import "../../src/Wire/Flatten/TGFlattenMessage.h"
#import "../../src/Screens/Chat/Items/TGMessageItem.h"
#import "../../src/Screens/Chat/Items/TGMessageItemBuilder.h"
#import "../../src/Screens/Chat/Items/TGMessageItemResolvedInputs.h"
#import "../../src/Model/TGReactionModels.h"
#import "../../src/TDLibClient/TGClient+Reactions.h"
#import "../support/tg_flatten_message_fixture.h"
#import <Foundation/Foundation.h>

static NSDictionary *TGChatRowReactionsMessage(void) {
	return @{
		@"@type" : @"message",
		@"id" : @5000000008,
		@"sender_id" : @{@"@type" : @"messageSenderUser", @"user_id" : @1001},
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000007,
		@"content" : @{
			@"@type" : @"messageText",
			@"text" : @{@"@type" : @"formattedText", @"text" : @"nice", @"entities" : @[]},
		},
		@"interaction_info" : @{
			@"@type" : @"messageInteractionInfo",
			@"view_count" : @0,
			@"reactions" : @{
				@"@type" : @"messageReactions",
				@"reactions" : @[
					@{@"@type" : @"messageReaction",
						@"type" : @{@"@type" : @"reactionTypeEmoji", @"emoji" : @"\U0001F44D"},
						@"total_count" : @3,
						@"is_chosen" : @YES},
					@{@"@type" : @"messageReaction",
						@"type" : @{@"@type" : @"reactionTypeEmoji", @"emoji" : @"\U00002764"},
						@"total_count" : @1,
						@"is_chosen" : @NO},
				],
			},
		},
	};
}

static TGFlattenContext *TGChatRowReactionsContext(void) {
	TGFlattenContext *context = TGFlattenMessageFixtureContext();
	context.reactionChips = ^NSArray *(NSDictionary *interactionInfo, int64_t chatId) {
		return [TGClient reactionChipsFromInteractionInfo:interactionInfo chatId:chatId];
	};
	context.reactionSummary = ^NSString *(NSArray *chips) {
		return [TGClient reactionSummaryFromChips:chips];
	};
	return context;
}

static NSString *TGChatRowReactionsReadEveryAccessor(TGReactionChip *chip) {
	return [NSString stringWithFormat:@"%@|%ld|%d|%d|%d|%@|%d|%@", chip.emoji, (long)chip.count,
		chip.chosen, chip.custom, chip.paid, chip.customEmojiId, chip.canGetAddedReactions,
		chip.label ?: @""];
}

static TGMessageItem *TGChatRowReactionsItem(NSDictionary *flat, NSArray *chips) {
	TGMessageItemResolvedInputs *resolved = [[TGMessageItemResolvedInputs alloc] init];
	resolved.reactionChips = chips;
	resolved.reactionRowSize = CGSizeMake(120, 28);
	resolved.stampText = @"19:38";
	return [TGMessageItemBuilder itemFromFlatMessage:flat
											  chatId:2001
									 reuseIdentifier:@"TGBubbleCell.Text"
										albumMembers:nil
											resolved:resolved];
}

TGTestOutcome TGChatRowReactionsTestEveryChipAccessorReadsTheTypedChip(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGFlattenMessage(TGChatRowReactionsMessage(), TGChatRowReactionsContext());
	NSArray *chips = [TGClient typedReactionChips:flat[@"reactionChips"]];

	TGTestExpectEqualInteger(&outcome, chips.count, 2,
		"both reactions of a flattened message must come back as chips");
	TGTestExpectTrue(&outcome, [TGClient reactionChipsFromMessage:flat chatId:2001].count == 2,
		"the chat row reader must hand back the same two chips");
	for (id entry in [TGClient reactionChipsFromMessage:flat chatId:2001]) {
		TGTestExpectTrue(&outcome, [entry isKindOfClass:TGReactionChip.class],
			"every chip a row reads must be a TGReactionChip, never a dictionary");
		TGTestExpectTrue(&outcome, TGChatRowReactionsReadEveryAccessor(entry).length > 0,
			"every accessor of the chip must be readable");
	}

	TGReactionChip *thumb = chips[0];
	TGTestExpectTrue(&outcome, [thumb.emoji isEqualToString:@"\U0001F44D"],
		"the first chip's emoji must round-trip unchanged");
	TGTestExpectEqualInteger(&outcome, thumb.count, 3, "the first chip's count must round-trip");
	TGTestExpectTrue(&outcome, thumb.chosen, "a reaction the account picked must read as chosen");
	TGTestExpectTrue(&outcome, [flat[@"reactions"] isEqualToString:@"\U0001F44D 3  \U00002764 1"],
		"the summary line must be built from the same chips");

	return outcome;
}

TGTestOutcome TGChatRowReactionsTestItemBuilderKeepsTheTypedChips(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGFlattenMessage(TGChatRowReactionsMessage(), TGChatRowReactionsContext());
	TGMessageItem *item = TGChatRowReactionsItem(flat, [TGClient typedReactionChips:flat[@"reactionChips"]]);

	TGTestExpectEqualInteger(&outcome, item.reactionChips.count, 2,
		"the item the chat row builds must carry both chips");
	for (id entry in item.reactionChips) {
		TGTestExpectTrue(&outcome, [entry isKindOfClass:TGReactionChip.class],
			"every chip on the built row must be a TGReactionChip");
		TGTestExpectTrue(&outcome, TGChatRowReactionsReadEveryAccessor(entry).length > 0,
			"every accessor of a chip on the built row must be readable");
	}

	return outcome;
}

TGTestOutcome TGChatRowReactionsTestStaleDictionaryChipsNeverReachAReader(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *stale = [TGFlattenMessage(TGChatRowReactionsMessage(), TGChatRowReactionsContext()) mutableCopy];
	stale[@"reactionChips"] = @[
		@{@"emoji" : @"\U0001F44D",
			@"count" : @3,
			@"chosen" : @YES},
		@{@"emoji" : @"\U00002764",
			@"count" : @1,
			@"chosen" : @NO},
	];

	NSArray *fromMessage = [TGClient reactionChipsFromMessage:stale chatId:2001];
	for (id entry in fromMessage)
		TGTestExpectTrue(&outcome, [entry isKindOfClass:TGReactionChip.class],
			"a dictionary left in a message from an older build must not reach a chip reader");
	TGTestExpectEqualInteger(&outcome, fromMessage.count, 0,
		"the stale dictionaries are dropped, not read, so the row waits for a fresh fetch");

	NSArray *resolved = [TGClient resolvedChips:stale[@"reactionChips"]];
	TGTestExpectEqualInteger(&outcome, resolved.count, 0,
		"the layout path must drop the stale dictionaries too");

	TGMessageItem *item = TGChatRowReactionsItem(stale, [TGClient typedReactionChips:stale[@"reactionChips"]]);
	TGTestExpectEqualInteger(&outcome, item.reactionChips.count, 0,
		"the row built from a stale message must have no chips rather than dictionaries");

	return outcome;
}
