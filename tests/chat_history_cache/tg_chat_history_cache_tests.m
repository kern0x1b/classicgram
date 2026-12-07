#import "tg_chat_history_cache_tests.h"
#import "TGChatHistoryCache.h"
#import "TGMessageModel.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include <unistd.h>

static NSString *TGTestCacheDirectory(void) {
	NSString *directory = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"tg-chat-history-host-test-%d", (int)getpid()]];
	[[NSFileManager defaultManager] removeItemAtPath:directory error:NULL];
	[[NSFileManager defaultManager] createDirectoryAtPath:directory
							  withIntermediateDirectories:YES attributes:nil error:NULL];
	return directory;
}

static void TGTestRemoveCacheDirectory(NSString *directory) {
	[[NSFileManager defaultManager] removeItemAtPath:directory error:NULL];
}

static NSString *TGTestChatHistoryCachePath(NSString *directory) {
	return [directory stringByAppendingPathComponent:@"chat-history.plist"];
}

// Spins the main run loop rather than sleeping: the disk load is applied on the main queue, so a blocked
// main thread would never let it land.
static BOOL TGTestWaitForCondition(BOOL (^condition)(void)) {
	for (int i = 0; i < 400; i++) {
		if (condition())
			return YES;
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	}
	return NO;
}

static BOOL TGTestWaitUntilLoaded(TGChatHistoryCache *cache) {
	return TGTestWaitForCondition(^BOOL{
		return cache.loaded;
	});
}

TGTestOutcome TGChatHistoryCacheTestMissingChatReturnsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied before the read");
	NSArray *messages = [cache messagesForChat:999 thread:0];

	TGTestExpectTrue(&outcome, messages == nil, "a chat that was never stored must return nil");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestCacheReleasedBeforePersistRunsDoesNotCrash(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	@autoreleasepool {
		TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
		[cache setMessages:@[ @{@"id" : @1} ] forChat:100 thread:0];
	}
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2.5];
	while ([deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];

	TGTestExpectTrue(&outcome, YES,
			"a cache released while its persist is pending must not crash when the persist runs");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestSetThenGetReturnsSameMessages(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	NSArray *stored = @[ @{@"id" : @1}, @{@"id" : @2} ];
	[cache setMessages:stored forChat:100 thread:0];
	NSArray *fetched = [cache messagesForChat:100 thread:0];

	TGTestExpectTrue(&outcome, [fetched isEqualToArray:stored],
			"the messages fetched back must equal the messages stored");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestSettingEmptyArrayRemovesEntry(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @1} ] forChat:100 thread:0];
	[cache setMessages:@[] forChat:100 thread:0];
	NSArray *fetched = [cache messagesForChat:100 thread:0];

	TGTestExpectTrue(&outcome, fetched == nil, "setting an empty array must remove the entry entirely");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestDifferentThreadsSameChatAreDistinctKeys(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @1} ] forChat:5 thread:0];
	[cache setMessages:@[ @{@"id" : @2} ] forChat:5 thread:7];

	NSArray *mainThread = [cache messagesForChat:5 thread:0];
	NSArray *otherThread = [cache messagesForChat:5 thread:7];

	TGTestExpectEqualInteger(&outcome, [mainThread.firstObject[@"id"] integerValue], 1,
			"the main thread of a chat must keep its own messages");
	TGTestExpectEqualInteger(&outcome, [otherThread.firstObject[@"id"] integerValue], 2,
			"a different thread of the same chat must not share the main thread's entry");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestOverCapacityEvictsOldestEntry(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @1} ] forChat:1 thread:0];
	[cache setMessages:@[ @{@"id" : @2} ] forChat:2 thread:0];
	[cache setMessages:@[ @{@"id" : @3} ] forChat:3 thread:0];
	[cache setMessages:@[ @{@"id" : @4} ] forChat:4 thread:0];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied before the reads");

	TGTestExpectTrue(&outcome, [cache messagesForChat:1 thread:0] == nil,
			"the oldest chat must be evicted once the cache holds more than its limit");
	TGTestExpectTrue(&outcome, [cache messagesForChat:2 thread:0] != nil,
			"the second-oldest chat must survive");
	TGTestExpectTrue(&outcome, [cache messagesForChat:3 thread:0] != nil,
			"the third chat must survive");
	TGTestExpectTrue(&outcome, [cache messagesForChat:4 thread:0] != nil,
			"the newest chat must survive");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestReinsertingKeyMovesItToNewest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @1} ] forChat:1 thread:0];
	[cache setMessages:@[ @{@"id" : @2} ] forChat:2 thread:0];
	[cache setMessages:@[ @{@"id" : @3} ] forChat:3 thread:0];
	[cache setMessages:@[ @{@"id" : @11} ] forChat:1 thread:0];
	[cache setMessages:@[ @{@"id" : @4} ] forChat:4 thread:0];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied before the reads");

	TGTestExpectTrue(&outcome, [cache messagesForChat:2 thread:0] == nil,
			"re-touching chat 1 must make chat 2 the oldest, so chat 2 is the one evicted");
	NSArray *chatOne = [cache messagesForChat:1 thread:0];
	TGTestExpectEqualInteger(&outcome, [chatOne.firstObject[@"id"] integerValue], 11,
			"chat 1 must carry the value it was re-set to, not its original value");
	TGTestExpectTrue(&outcome, [cache messagesForChat:3 thread:0] != nil,
			"chat 3 must survive");
	TGTestExpectTrue(&outcome, [cache messagesForChat:4 thread:0] != nil,
			"chat 4 must survive");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestClearRemovesEveryEntry(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @1} ] forChat:1 thread:0];
	[cache setMessages:@[ @{@"id" : @2} ] forChat:2 thread:0];
	[cache clear];

	TGTestExpectTrue(&outcome, [cache messagesForChat:1 thread:0] == nil, "clear must drop chat 1");
	TGTestExpectTrue(&outcome, [cache messagesForChat:2 thread:0] == nil, "clear must drop chat 2");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestMemoryWarningNotificationClearsCache(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @1} ] forChat:1 thread:0];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:UIApplicationDidReceiveMemoryWarningNotification
					  object:nil];

	TGTestExpectTrue(&outcome, [cache messagesForChat:1 thread:0] == nil,
			"a memory warning must clear every cached chat's history");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestPersistThenFreshInstanceLoadsSameMessages(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	@autoreleasepool {
		TGChatHistoryCache *writer = [[TGChatHistoryCache alloc] initWithDirectory:directory];
		[writer setMessages:@[ @{@"id" : @1, @"text" : @"hello"} ] forChat:42 thread:0];
		[writer persist];

		BOOL wroteFile = TGTestWaitForCondition(^BOOL{
			return [[NSFileManager defaultManager] fileExistsAtPath:TGTestChatHistoryCachePath(directory)];
		});
		TGTestExpectTrue(&outcome, wroteFile, "persist must eventually write the cache file to disk");
	}

	TGChatHistoryCache *reader = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(reader), "the disk load must be applied before the read");
	NSArray *reloaded = [reader messagesForChat:42 thread:0];

	TGTestExpectEqualInteger(&outcome, reloaded.count, 1, "a fresh instance must load the persisted chat");
	TGTestExpectTrue(&outcome, [reloaded.firstObject[@"text"] isEqualToString:@"hello"],
			"the reloaded message must carry the same fields that were persisted");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestPersistWithNoMessagesRemovesStaleFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @1} ] forChat:7 thread:0];
	[cache persist];
	TGTestWaitForCondition(^BOOL{
		return [[NSFileManager defaultManager] fileExistsAtPath:TGTestChatHistoryCachePath(directory)];
	});

	[cache clear];
	[cache persist];
	BOOL fileGone = TGTestWaitForCondition(^BOOL{
		return ![[NSFileManager defaultManager] fileExistsAtPath:TGTestChatHistoryCachePath(directory)];
	});

	TGTestExpectTrue(&outcome, fileGone, "persisting an empty cache must remove the stale file on disk");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestSwitchingAwayAndBackKeepsQueuedWrites(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the initial disk load must be applied first");
	[cache setMessages:@[ @{@"id" : @1, @"text" : @"kept"} ] forChat:9 thread:0];
	[cache setAccountScope:@"1"];
	[cache setAccountScope:nil];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the scope's disk load must be applied before the read");

	NSArray *back = [cache messagesForChat:9 thread:0];
	TGTestExpectEqualInteger(&outcome, back.count, 1,
			"messages written before a switch must still be there after switching back, "
			"even when that write was still queued when the account was read again");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestRemovalAfterQueuedWriteStaysRemoved(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the initial disk load must be applied first");
	[cache setMessages:@[ @{@"id" : @1} ] forChat:7 thread:0];
	[cache persist];
	[cache clear];
	[cache persist];

	TGChatHistoryCache *reader = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(reader), "the disk load must be applied before the read");
	TGTestExpectTrue(&outcome, [reader messagesForChat:7 thread:0] == nil,
			"clearing and persisting an empty cache must not let an earlier queued write "
			"bring the chat back");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

static void TGTestWriteCacheFile(NSString *directory, id contents) {
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:contents
															  format:NSPropertyListBinaryFormat_v1_0
															 options:0
															   error:NULL];
	[data writeToFile:TGTestChatHistoryCachePath(directory) atomically:YES];
}

static NSDictionary *TGTestStaleMessageFile(void) {
	return @{@"100:0" : @[ @{@"id" : @1,
		@"reactions" : @"\U0001F44D 3",
		@"reactionChips" : @[ @{@"emoji" : @"\U0001F44D",
			@"count" : @3,
			@"chosen" : @YES} ]} ]};
}

TGTestOutcome TGChatHistoryCacheTestUnversionedFileIsDiscarded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGTestWriteCacheFile(directory, TGTestStaleMessageFile());
	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];

	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied before the read");
	TGTestExpectTrue(&outcome, [cache messagesForChat:100 thread:0] == nil,
		"a cache written before versioning must not restore, since its message shape is unknown");
	TGTestExpectTrue(&outcome, ![[NSFileManager defaultManager] fileExistsAtPath:TGTestChatHistoryCachePath(directory)],
		"an unversioned cache file must be removed on start");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestAnotherFormatIsDiscarded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGTestWriteCacheFile(directory, @{@"format" : @(TGChatHistoryCacheFormat + 1),
		@"payload" : TGTestStaleMessageFile()});
	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];

	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied before the read");
	TGTestExpectTrue(&outcome, [cache messagesForChat:100 thread:0] == nil,
		"a cache written at a different format must not restore");
	TGTestExpectTrue(&outcome, ![[NSFileManager defaultManager] fileExistsAtPath:TGTestChatHistoryCachePath(directory)],
		"a cache at a different format must be removed on start");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestMatchingFormatRestores(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGTestWriteCacheFile(directory, @{@"format" : @(TGChatHistoryCacheFormat),
		@"payload" : @{@"100:0" : @[ @{@"id" : @1,
			@"reactions" : @"\U0001F44D 3"} ]}});
	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied before the read");
	NSArray *restored = [cache messagesForChat:100 thread:0];

	TGTestExpectEqualInteger(&outcome, restored.count, 1,
		"a cache written at the current format must restore its messages");
	TGTestExpectTrue(&outcome, [restored.firstObject[@"reactions"] isEqualToString:@"\U0001F44D 3"],
		"the restored message must come back as it was stored");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

static NSArray *TGTestTypedHistoryMessages(NSInteger count) {
	NSMutableArray *messages = [NSMutableArray arrayWithCapacity:count];
	for (NSInteger index = 0; index < count; index++) {
		NSDictionary *content = TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{
				@"text" : @"a persisted message body with enough text to measure conversion cost",
			}),
		});
		NSDictionary *json = TDFixtureJSON(@"message", @{
			@"id" : @(index + 1),
			@"chat_id" : @100,
			@"content" : content,
		});
		TDError *error = nil;
		TDMessage *typed = [TDMessage objectWithJSON:json error:&error];
		[messages addObject:@{TGMessageModelKey : typed}];
	}
	return messages;
}

static NSDictionary *TGTestOpenHistoryPayload(NSInteger messagesPerChat) {
	NSMutableDictionary *payload = [NSMutableDictionary dictionary];
	for (NSInteger chat = 0; chat < 3; chat++) {
		NSMutableArray *messages = [NSMutableArray arrayWithCapacity:messagesPerChat];
		for (NSInteger index = 0; index < messagesPerChat; index++) {
			NSDictionary *content = TDFixtureJSON(@"messageText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{
					@"text" : @"a persisted message body with enough text to measure decode cost",
				}),
			});
			NSDictionary *json = TDFixtureJSON(@"message", @{
				@"id" : @(index + 1),
				@"chat_id" : @(100 + chat),
				@"content" : content,
			});
			[messages addObject:@{TGMessageModelKey : json}];
		}
		payload[[NSString stringWithFormat:@"%lld:0", (long long)(100 + chat)]] = messages;
	}
	return @{@"format" : @(TGChatHistoryCacheFormat), @"payload" : payload};
}

TGTestOutcome TGChatHistoryCacheTestChatOpenHistoryDecodeCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();
	const NSInteger messagesPerChat = 150;
	TGTestWriteCacheFile(directory, TGTestOpenHistoryPayload(messagesPerChat));

	TGChatHistoryCache *cold = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	// The first open pays for the disk load (read, decode, merge) before the first read can answer.
	CFAbsoluteTime firstStart = CFAbsoluteTimeGetCurrent();
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cold), "the cold instance's disk load must be applied");
	[cold messagesForChat:100 thread:0];
	double firstMs = (CFAbsoluteTimeGetCurrent() - firstStart) * 1000.0;
	fprintf(stdout, "       CHAT_OPEN_FIRST_MS %.2f\n", firstMs);

	TGChatHistoryCache *warm = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(warm), "the warm instance's disk load must be applied");
	CFAbsoluteTime mergeStart = CFAbsoluteTimeGetCurrent();
	NSArray *restored = [warm messagesForChat:100 thread:0];
	double mergeMs = (CFAbsoluteTimeGetCurrent() - mergeStart) * 1000.0;
	fprintf(stdout, "       CHAT_OPEN_MERGE_MS %.2f\n", mergeMs);

	TGTestExpectEqualInteger(&outcome, restored.count, messagesPerChat,
		"chat open must restore the persisted history from the cache");
	TGTestExpectTrue(&outcome, [restored.firstObject[TGMessageModelKey] isKindOfClass:TDMessage.class],
		"the restored history must carry typed messages");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestPersistConversionCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();
	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	NSArray *messages = TGTestTypedHistoryMessages(150);
	for (NSInteger chat = 0; chat < 3; chat++)
		[cache setMessages:messages forChat:100 + chat thread:0];

	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	[cache persist];
	double elapsed = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
	fprintf(stdout, "       PERSIST_CONVERSION_MS %.2f\n", elapsed);

	BOOL wrote = TGTestWaitForCondition(^BOOL{
		return [[NSFileManager defaultManager] fileExistsAtPath:TGTestChatHistoryCachePath(directory)];
	});
	TGTestExpectTrue(&outcome, wrote, "persist must still write the cache file after the conversion moved");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestPersistSnapshotsMutableInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();
	@autoreleasepool {
		TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
		TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied before writes");
		NSMutableArray *messages = [TGTestTypedHistoryMessages(3) mutableCopy];
		[cache setMessages:messages forChat:77 thread:0];
		[cache persist];
		[messages removeAllObjects];
		[messages addObject:@{TGMessageModelKey : TDFixtureJSON(@"message", @{@"id" : @999})}];
		BOOL wrote = TGTestWaitForCondition(^BOOL{
			return [[NSFileManager defaultManager] fileExistsAtPath:TGTestChatHistoryCachePath(directory)];
		});
		TGTestExpectTrue(&outcome, wrote,
			"persist must write even when the caller mutates the input array afterwards");
	}

	TGChatHistoryCache *reader = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(reader), "the reader's disk load must be applied before the read");
	NSArray *restored = [reader messagesForChat:77 thread:0];
	TGTestExpectEqualInteger(&outcome, restored.count, 3,
		"the persisted file must hold the array as it was when persist was called");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

// The payload dictionary of the cache file on disk, or nil when there is no file.
static NSDictionary *TGTestPayloadOnDisk(NSString *directory) {
	NSDictionary *envelope = [NSDictionary dictionaryWithContentsOfFile:TGTestChatHistoryCachePath(directory)];
	NSDictionary *payload = envelope[@"payload"];
	return [payload isKindOfClass:NSDictionary.class] ? payload : nil;
}

TGTestOutcome TGChatHistoryCacheTestClearDuringPendingLoadStaysCleared(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGTestWriteCacheFile(directory, @{@"format" : @(TGChatHistoryCacheFormat),
		@"payload" : @{@"100:0" : @[ @{@"id" : @1, @"text" : @"old"} ]}});
	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[] forChat:100 thread:0];
	[cache setMessages:@[ @{@"id" : @2, @"text" : @"new"} ] forChat:200 thread:0];

	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied");
	TGTestExpectTrue(&outcome, [cache messagesForChat:100 thread:0] == nil,
		"a chat cleared while the load was pending must not come back from the stored copy");
	TGTestExpectTrue(&outcome, [cache messagesForChat:200 thread:0] != nil,
		"a write made while the load was pending must survive the load");

	[cache persist];
	BOOL wrote = TGTestWaitForCondition(^BOOL{
		return TGTestPayloadOnDisk(directory)[@"200:0"] != nil;
	});
	TGTestExpectTrue(&outcome, wrote, "persist must write the chat that was kept");
	TGTestExpectTrue(&outcome, TGTestPayloadOnDisk(directory)[@"100:0"] == nil,
		"persist must not write the old history of a chat cleared while the load was pending");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestWriteBeforeLoadSurvivesLoad(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGTestWriteCacheFile(directory, @{@"format" : @(TGChatHistoryCacheFormat),
		@"payload" : @{@"100:0" : @[ @{@"id" : @1, @"text" : @"stored"} ],
			@"200:0" : @[ @{@"id" : @2, @"text" : @"stored"} ]}});
	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	[cache setMessages:@[ @{@"id" : @3, @"text" : @"fresh"} ] forChat:200 thread:0];

	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied");
	NSArray *untouched = [cache messagesForChat:100 thread:0];
	NSArray *written = [cache messagesForChat:200 thread:0];
	TGTestExpectEqualInteger(&outcome, untouched.count, 1,
		"a stored chat with no write this session must be merged in when the load lands");
	TGTestExpectTrue(&outcome, [written.firstObject[@"text"] isEqualToString:@"fresh"],
		"a write made before the load lands must not be replaced by the stored copy");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}

TGTestOutcome TGChatHistoryCacheTestPersistBeforeLoadIsDeferred(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSString *directory = TGTestCacheDirectory();

	TGTestWriteCacheFile(directory, @{@"format" : @(TGChatHistoryCacheFormat),
		@"payload" : @{@"100:0" : @[ @{@"id" : @1, @"text" : @"stored"} ]}});
	TGChatHistoryCache *cache = [[TGChatHistoryCache alloc] initWithDirectory:directory];
	// With nothing in memory yet, a persist that ran now would remove the file that still holds the stored chat.
	[cache persist];

	TGTestExpectTrue(&outcome, TGTestWaitUntilLoaded(cache), "the disk load must be applied");
	BOOL keptOnDisk = TGTestWaitForCondition(^BOOL{
		return TGTestPayloadOnDisk(directory)[@"100:0"] != nil;
	});
	TGTestExpectTrue(&outcome, keptOnDisk,
		"a persist requested before the load must wait for it, then write the merged history");
	NSArray *merged = [cache messagesForChat:100 thread:0];
	TGTestExpectTrue(&outcome, [merged.firstObject[@"text"] isEqualToString:@"stored"],
		"the stored chat must be in memory after the deferred persist");

	TGTestRemoveCacheDirectory(directory);
	return outcome;
}
