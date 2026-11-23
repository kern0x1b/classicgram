#import "tg_cold_start_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TGVersionedCache.h"
#import "UIKit.h"
#import <Foundation/Foundation.h>
#import <CoreText/CoreText.h>
#import <dispatch/dispatch.h>
#import <mach/mach_time.h>

static double TGColdStartMilliseconds(uint64_t begin, uint64_t end) {
	static mach_timebase_info_data_t info;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ mach_timebase_info(&info); });
	return (double)(end - begin) * (double)info.numer / (double)info.denom / 1000000.0;
}

static NSArray *TGColdStartSnapshotRows(NSUInteger count) {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:count];
	for (NSUInteger i = 0; i < count; i++) {
		[rows addObject:TDFixtureJSON(@"chat", @{
			@"id" : @(7000000000LL + (long long)i),
			@"title" : [NSString stringWithFormat:@"Chat %lu", (unsigned long)i],
			@"type" : TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @(1000 + i) }),
			@"positions" : @[ TDFixtureJSON(@"chatPosition", @{
				@"list" : TDFixtureJSON(@"chatListMain", @{}),
				@"order" : [NSString stringWithFormat:@"%lld", (long long)((count - i) * 1048576LL)],
			}) ],
			@"unread_count" : @(i % 5),
			@"last_message" : TDFixtureJSON(@"message", @{
				@"id" : @(i + 1),
				@"date" : @(1700000000 + i),
				@"content" : TDFixtureJSON(@"messageText", @{
					@"text" : TDFixtureJSON(@"formattedText", @{
						@"text" : [NSString stringWithFormat:@"Message %lu", (unsigned long)i],
						@"entities" : @[],
					}),
				}),
			}),
		})];
	}
	return rows;
}

static NSDictionary *TGColdStartWidthsEntries(NSUInteger count) {
	NSMutableDictionary *entries = [NSMutableDictionary dictionaryWithCapacity:count];
	for (NSUInteger i = 0; i < count; i++) {
		NSString *key = [NSString stringWithFormat:@"v2|Helvetica|14.00|2.00|300.0x20.0|0|1|%064x", (unsigned int)i];
		entries[key] = @[ @(120.5 + (double)(i % 30)), @17.0 ];
	}
	return entries;
}

TGTestOutcome TGColdStartTestSnapshotParseCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSArray *rows = TGColdStartSnapshotRows(200);

	uint64_t begin = mach_absolute_time();
	NSData *data = [NSJSONSerialization dataWithJSONObject:rows options:0 error:NULL];
	uint64_t serialized = mach_absolute_time();
	id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
	uint64_t parsedAt = mach_absolute_time();
	NSMutableArray *chats = [NSMutableArray arrayWithCapacity:[(NSArray *)parsed count]];
	for (id entry in (NSArray *)parsed) {
		TDChat *chat = [entry isKindOfClass:NSDictionary.class] ? [TDChat objectWithJSON:entry] : nil;
		if (chat.identifier)
			[chats addObject:chat];
	}
	uint64_t decoded = mach_absolute_time();

	fprintf(stdout, "PERF-COLD host snapshot bytes=%lu serialize=%.3fms parse=%.3fms decode=%.3fms total=%.3fms\n",
		(unsigned long)data.length,
		TGColdStartMilliseconds(begin, serialized),
		TGColdStartMilliseconds(serialized, parsedAt),
		TGColdStartMilliseconds(parsedAt, decoded),
		TGColdStartMilliseconds(begin, decoded));

	TGTestExpectTrue(&outcome, data.length > 0, "a 200-chat snapshot must serialize to a non-empty payload");
	TGTestExpectTrue(&outcome, [parsed isKindOfClass:NSArray.class] && [(NSArray *)parsed count] == 200,
		"the parsed snapshot must contain all 200 rows");
	TGTestExpectEqualInteger(&outcome, chats.count, 200,
		"every snapshot row must decode into a chat with an identifier");
	TGTestExpectEqualLongLong(&outcome, ((TDChat *)chats.firstObject).identifier, 7000000000LL,
		"the first decoded chat must keep the persisted id");
	return outcome;
}

TGTestOutcome TGColdStartTestWidthsPlistCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *entries = TGColdStartWidthsEntries(400);

	uint64_t begin = mach_absolute_time();
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:entries
		format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
	uint64_t serialized = mach_absolute_time();
	id plist = [NSPropertyListSerialization propertyListWithData:data
		options:NSPropertyListImmutable format:NULL error:NULL];
	uint64_t parsed = mach_absolute_time();

	fprintf(stdout, "PERF-COLD host widths bytes=%lu serialize=%.3fms parse=%.3fms total=%.3fms\n",
		(unsigned long)data.length,
		TGColdStartMilliseconds(begin, serialized),
		TGColdStartMilliseconds(serialized, parsed),
		TGColdStartMilliseconds(begin, parsed));

	TGTestExpectTrue(&outcome, data.length > 0, "the widths cache must serialize to a non-empty payload");
	TGTestExpectTrue(&outcome, [plist isKindOfClass:NSDictionary.class],
		"the widths cache must parse back as a dictionary");
	TGTestExpectEqualInteger(&outcome, [(NSDictionary *)plist count], 400,
		"the widths cache must keep all 400 entries");
	TGTestExpectTrue(&outcome, [plist isEqualToDictionary:entries],
		"the widths cache round-trip must preserve every value");
	return outcome;
}

TGTestOutcome TGColdStartTestWidthVerificationCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableArray *texts = [NSMutableArray arrayWithCapacity:200];
	for (NSUInteger i = 0; i < 200; i++)
		[texts addObject:[NSString stringWithFormat:@"Message %lu with a reasonably long text to measure", (unsigned long)i]];
	UIFont *font = [UIFont systemFontOfSize:16.0];
	uint64_t begin = mach_absolute_time();
	CGFloat total = 0;
	for (NSString *text in texts) {
		NSAttributedString *attributed = [[NSAttributedString alloc] initWithString:text
			attributes:@{NSFontAttributeName : font}];
		CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
		CGFloat ascent = 0, descent = 0, leading = 0;
		total += CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
		CFRelease(line);
	}
	uint64_t end = mach_absolute_time();

	fprintf(stdout, "PERF-COLD host width verification proxy keys=200 total=%.3fms\n",
		TGColdStartMilliseconds(begin, end));

	TGTestExpectTrue(&outcome, total > 0, "a text measurement pass must produce a positive total width");
	return outcome;
}

TGTestOutcome TGColdStartTestFoldersPlistCost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:8];
	for (NSInteger i = 0; i < 8; i++)
		[rows addObject:@{@"id" : @(i + 1), @"title" : [NSString stringWithFormat:@"Folder %ld", (long)i]}];
	NSDictionary *envelope = TGVersionedEnvelopeForPayload(rows, 1);
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:envelope
		format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
	NSString *directory = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
	NSString *path = [directory stringByAppendingPathComponent:@"tg-cold-start-folders.plist"];
	[data writeToFile:path atomically:YES];

	uint64_t begin = mach_absolute_time();
	id payload = TGVersionedPayloadAtPath(path, 1, @"folder list");
	uint64_t parsed = mach_absolute_time();
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];

	fprintf(stdout, "PERF-COLD host folders bytes=%lu read+parse=%.3fms\n",
		(unsigned long)data.length, TGColdStartMilliseconds(begin, parsed));

	TGTestExpectTrue(&outcome, [payload isKindOfClass:NSArray.class],
		"the folder envelope must return its array payload");
	TGTestExpectEqualInteger(&outcome, [(NSArray *)payload count], 8,
		"the folder envelope must keep all folders");
	return outcome;
}
