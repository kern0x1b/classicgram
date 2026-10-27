#import "tg_chat_list_coalescing_tests.h"
#import "../../src/Screens/ChatList/TGAvatarArrivalCoalescer.h"
#import "../../src/Screens/ChatList/Cells/TGChatRowFontCache.h"

@interface TGChatListCoalescingTestScheduler : NSObject
@property (nonatomic, strong) NSMutableArray *queued;
@end

@implementation TGChatListCoalescingTestScheduler

- (instancetype)init {
	self = [super init];
	if (self)
		_queued = [NSMutableArray array];
	return self;
}

- (void)runQueued {
	NSArray *blocks = [self.queued copy];
	[self.queued removeAllObjects];
	for (dispatch_block_t block in blocks)
		block();
}

@end

TGTestOutcome TGChatListCoalescingTestArrivalsInOneTurnFlushOnce(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatListCoalescingTestScheduler *scheduler = [[TGChatListCoalescingTestScheduler alloc] init];
	__block NSSet *flushedKeys = nil;
	TGAvatarArrivalCoalescer *coalescer = [[TGAvatarArrivalCoalescer alloc]
			initWithSchedule:^(dispatch_block_t block) {
				[scheduler.queued addObject:block];
			}
					   flush:^(NSSet *avatarKeys) {
						   flushedKeys = avatarKeys;
					   }];

	NSArray *arrivals = @[ @"chat.1", @"chat.2", @"chat.1", @"chat.3", @"", @"chat.2", @"chat.4", @"chat.5", @"chat.3", @"chat.6" ];
	for (NSString *key in arrivals)
		[coalescer noteArrivalForKey:key];

	TGTestExpectEqualInteger(&outcome, (NSInteger)scheduler.queued.count, 1,
			"ten arrivals in one turn schedule a single flush");
	TGTestExpectEqualInteger(&outcome, (NSInteger)coalescer.flushCount, 0,
			"no flush runs before the scheduled block does");

	[scheduler runQueued];

	TGTestExpectEqualInteger(&outcome, (NSInteger)coalescer.flushCount, 1,
			"the batch flushes once, not once per arrival");
	TGTestExpectEqualInteger(&outcome, (NSInteger)flushedKeys.count, 6,
			"the one flush carries each distinct arrived key once");
	TGTestExpectTrue(&outcome, [flushedKeys containsObject:@"chat.6"] && [flushedKeys containsObject:@"chat.1"],
			"the flush carries the keys that arrived in the turn");
	return outcome;
}

TGTestOutcome TGChatListCoalescingTestSecondTurnFlushesAgain(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatListCoalescingTestScheduler *scheduler = [[TGChatListCoalescingTestScheduler alloc] init];
	__block NSUInteger flushes = 0;
	TGAvatarArrivalCoalescer *coalescer = [[TGAvatarArrivalCoalescer alloc]
			initWithSchedule:^(dispatch_block_t block) {
				[scheduler.queued addObject:block];
			}
					   flush:^(NSSet *avatarKeys) {
						   flushes++;
					   }];

	[coalescer noteArrivalForKey:@"chat.1"];
	[coalescer noteArrivalForKey:@"chat.2"];
	[scheduler runQueued];

	[coalescer noteArrivalForKey:@"chat.3"];
	TGTestExpectEqualInteger(&outcome, (NSInteger)scheduler.queued.count, 1,
			"an arrival after a flush schedules the next flush");
	[scheduler runQueued];

	TGTestExpectEqualInteger(&outcome, (NSInteger)flushes, 2,
			"two turns with arrivals make two flushes");
	TGTestExpectEqualInteger(&outcome, (NSInteger)coalescer.flushCount, 2,
			"the flush counter agrees with the flushes that ran");
	return outcome;
}

TGTestOutcome TGChatListCoalescingTestEmptyKeyIsNotQueued(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatListCoalescingTestScheduler *scheduler = [[TGChatListCoalescingTestScheduler alloc] init];
	TGAvatarArrivalCoalescer *coalescer = [[TGAvatarArrivalCoalescer alloc]
			initWithSchedule:^(dispatch_block_t block) {
				[scheduler.queued addObject:block];
			}
					   flush:^(NSSet *avatarKeys) {
					   }];

	[coalescer noteArrivalForKey:@""];
	[coalescer noteArrivalForKey:nil];
	TGTestExpectEqualInteger(&outcome, (NSInteger)scheduler.queued.count, 0,
			"an empty or missing avatar key schedules nothing");
	return outcome;
}

TGTestOutcome TGChatRowFontCacheTestBuildsEachRoleOnceForAGivenDelta(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatRowFontCache *cache = [[TGChatRowFontCache alloc] initWithFactory:^id(TGChatRowFontRole role, double delta) {
		return [[NSObject alloc] init];
	}];

	id first = nil;
	BOOL sameObject = YES;
	for (NSInteger cell = 0; cell < 1000; cell++) {
		for (NSInteger role = 0; role < TGChatRowFontRoleCount; role++) {
			id font = [cache fontForRole:(TGChatRowFontRole)role delta:0];
			if (cell == 0 && role == TGChatRowFontRoleTitle)
				first = font;
			if (cell == 999 && role == TGChatRowFontRoleTitle && font != first)
				sameObject = NO;
		}
	}

	TGTestExpectEqualInteger(&outcome, (NSInteger)cache.factoryCalls, (NSInteger)TGChatRowFontRoleCount,
			"1000 cells that each ask for four roles build four fonts in total");
	TGTestExpectTrue(&outcome, sameObject,
			"a later cell gets the same font object the first cell got");
	return outcome;
}

TGTestOutcome TGChatRowFontCacheTestRebuildsEveryRoleWhenDeltaChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatRowFontCache *cache = [[TGChatRowFontCache alloc] initWithFactory:^id(TGChatRowFontRole role, double delta) {
		return [NSNumber numberWithDouble:delta];
	}];

	for (NSInteger role = 0; role < TGChatRowFontRoleCount; role++)
		[cache fontForRole:(TGChatRowFontRole)role delta:0];
	NSNumber *scaled = [cache fontForRole:TGChatRowFontRoleTitle delta:2];

	TGTestExpectEqualInteger(&outcome, (NSInteger)cache.factoryCalls, (NSInteger)TGChatRowFontRoleCount + 1,
			"a new font size builds only the font a cell asks for, the others wait");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[scaled doubleValue], 2,
			"the title font after the change comes from the new size");
	for (NSInteger role = 0; role < TGChatRowFontRoleCount; role++)
		[cache fontForRole:(TGChatRowFontRole)role delta:2];
	TGTestExpectEqualInteger(&outcome, (NSInteger)cache.factoryCalls, (NSInteger)(2 * TGChatRowFontRoleCount),
			"after the change every role is built once more, for the new size");
	return outcome;
}
