#import "tg_chat_row_reactions_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGFlattenContext.h"
#import "../../src/Wire/Flatten/TGFlattenMessages.h"
#import "../../src/Wire/Message/TGMessagePresentation.h"
#import "../../src/Screens/Chat/Items/TGMessageItem.h"
#import "../../src/Screens/Chat/Items/TGMessageItemBuilder.h"
#import "../../src/Screens/Chat/Items/TGMessageItemResolvedInputs.h"
#import "../../src/Model/TGReactionModels.h"
#import "../../src/TDLibClient/TGClient+Reactions.h"
#import "../../src/Stores/TGChatHistoryCache.h"
#import "../../src/Storage/TGDiskCache.h"
#import "../../src/Utilities/TGVersionedCache.h"
#import "../support/tg_flatten_message_fixture.h"
#import <Foundation/Foundation.h>

@interface TGDiskCache (TGChatRowReactionsScopedPath)
+ (NSString *)snapshotPathForName:(NSString *)name scope:(NSString *)scope;
@end

static NSDictionary *TGChatRowReactionsMessage(void) {
	return TDFixtureJSON(@"message", @{
		@"id" : @5000000008,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000007,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"nice", @"entities" : @[]}),
		}),
		@"interaction_info" : TDFixtureJSON(@"messageInteractionInfo", @{
			@"view_count" : @0,
			@"reactions" : TDFixtureJSON(@"messageReactions", @{
				@"reactions" : @[
					TDFixtureJSON(@"messageReaction", @{
						@"type" : TDFixtureJSON(@"reactionTypeEmoji", @{ @"emoji" : @"\U0001F44D"}),
						@"total_count" : @3,
						@"is_chosen" : @YES}),
					TDFixtureJSON(@"messageReaction", @{
						@"type" : TDFixtureJSON(@"reactionTypeEmoji", @{ @"emoji" : @"\U00002764"}),
						@"total_count" : @1,
						@"is_chosen" : @NO}),
				],
			}),
		}),
	});
}

static TGFlattenContext *TGChatRowReactionsContext(void) {
	TGFlattenContext *context = TGFlattenMessageFixtureContext();
	context.reactionChips = ^NSArray *(TDMessageInteractionInfo *interactionInfo, int64_t chatId) {
		return [TGClient reactionChipsFromTypedInfo:interactionInfo chatId:chatId];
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
	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:flat context:TGChatRowReactionsContext()];
	NSArray *chips = presented.reactionChips;

	TGTestExpectEqualInteger(&outcome, chips.count, 2,
		"both reactions of a flattened message must come back as chips");
	TGTestExpectTrue(&outcome, presented.reactionChips.count == 2,
		"the chat row reader must hand back the same two chips");
	for (id entry in presented.reactionChips) {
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
	TGTestExpectTrue(&outcome, [presented.reactions isEqualToString:@"\U0001F44D 3  \U00002764 1"],
		"the summary line must be built from the same chips");

	return outcome;
}

TGTestOutcome TGChatRowReactionsTestItemBuilderKeepsTheTypedChips(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGFlattenMessage(TGChatRowReactionsMessage(), TGChatRowReactionsContext());
	TGMessageItem *item = TGChatRowReactionsItem(flat, [TGMessagePresentation presentationOfFlat:flat context:TGChatRowReactionsContext()].reactionChips);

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

	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:stale context:TGChatRowReactionsContext()];
	for (id entry in presented.reactionChips)
		TGTestExpectTrue(&outcome, [entry isKindOfClass:TGReactionChip.class],
			"a dictionary left under reactionChips by an older build must never reach a chip reader");
	TGTestExpectEqualInteger(&outcome, presented.reactionChips.count, 2,
		"the chips come from the typed interaction info, so the stale dictionaries do not replace them");

	TGTestExpectEqualInteger(&outcome, TGReactionTypedElements(@[ @{@"emoji" : @"\U0001F44D"} ], TGReactionReactor.class).count, 0,
		"a reactor list with a dictionary in it must not reach the reactor rows");

	return outcome;
}

// The disk load is applied on the main queue, so the run loop is spun until it lands (bounded wait).
static BOOL TGChatRowReactionsWaitUntilLoaded(TGChatHistoryCache *cache) {
	for (int i = 0; i < 400 && !cache.loaded; i++)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return cache.loaded;
}

TGTestOutcome TGChatRowReactionsTestRestoredFormatFileRebuildsRowsWithoutDictionaries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"tg-chat-row-reactions-host-test-%d", (int)getpid()]];
	[[NSFileManager defaultManager] createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:NULL];

	NSDictionary *stale = @{@"id" : @5000000008,
		@"reactions" : @"\U0001F44D 3  \U00002764 1",
		@"reactionChips" : @[
			@{@"emoji" : @"\U0001F44D",
				@"count" : @3,
				@"chosen" : @YES},
			@{@"emoji" : @"\U00002764",
				@"count" : @1,
				@"chosen" : @NO},
		]};
	NSDictionary *envelope = TGVersionedEnvelopeForPayload(@{@"2001:0" : @[ stale ]}, TGChatHistoryCacheFormat);
	[envelope writeToFile:[directory stringByAppendingPathComponent:@"chat-history.plist"] atomically:YES];

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGChatRowReactionsWaitUntilLoaded(cache), "the disk load must be applied before the read");
	NSArray *restored = [cache messagesForChat:2001 thread:0];
	TGTestExpectEqualInteger(&outcome, restored.count, 1,
		"a file at the current format must restore the message it holds");

	NSDictionary *restoredMessage = restored.firstObject;
	NSArray *restoredChips = TGReactionTypedElements(restoredMessage[@"reactionChips"], TGReactionChip.class);
	TGTestExpectEqualInteger(&outcome, restoredChips.count, 0,
		"the restored message's chips must not be read as chips, since they are dictionaries");

	TGMessageItem *item = TGChatRowReactionsItem(restoredMessage, restoredChips);
	TGTestExpectEqualInteger(&outcome, item.reactionChips.count, 0,
		"the row rebuilt from the restored message must carry no dictionary chips");

	[[NSFileManager defaultManager] removeItemAtPath:directory error:NULL];
	return outcome;
}

TGTestOutcome TGChatRowReactionsTestOldInstalledStateIsDiscarded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSFileManager *files = [NSFileManager defaultManager];
	NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"tg-chat-row-reactions-old-state-%d", (int)getpid()]];
	[files removeItemAtPath:directory error:NULL];
	[files createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:NULL];

	NSDictionary *oldMessage = @{@"id" : @5000000009,
		@"reactions" : @"\U0001F44D 3",
		@"reactionChips" : @[
			@{@"emoji" : @"\U0001F44D",
				@"count" : @3,
				@"chosen" : @YES},
		]};
	NSString *chatHistoryPath = [directory stringByAppendingPathComponent:@"chat-history.plist"];
	[@{@"2001:0" : @[ oldMessage ]} writeToFile:chatHistoryPath atomically:YES];

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGChatRowReactionsWaitUntilLoaded(cache), "the disk load must be applied before the read");
	TGTestExpectTrue(&outcome, [cache messagesForChat:2001 thread:0] == nil,
		"a chat history file written before versioning must not restore its dictionary chips");
	TGTestExpectTrue(&outcome, ![files fileExistsAtPath:chatHistoryPath],
		"an unversioned chat history file must be removed on start");

	NSString *foldersPath = [TGDiskCache snapshotPathForName:@"folders" scope:@"host-test-old-state"];
	[@[ @{@"id" : @1,
		@"title" : @"Work"} ] writeToFile:foldersPath
							   atomically:YES];
	TGTestExpectTrue(&outcome, TGVersionedPayloadAtPath(foldersPath, 1, @"folder list") == nil,
		"a folder list written before versioning must not restore");
	TGTestExpectTrue(&outcome, ![files fileExistsAtPath:foldersPath],
		"an unversioned folder list must be removed on start");

	[files removeItemAtPath:foldersPath error:NULL];
	[files removeItemAtPath:directory error:NULL];
	return outcome;
}
