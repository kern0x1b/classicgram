#import "tg_user_status_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "../../src/TDLibClient/TGUserStatusDerivation.h"
#import "TGStrings.h"
#import <Foundation/Foundation.h>
#import <time.h>

static NSInteger TGUserStatusCalendarDayDelta(time_t candidate, time_t now) {
	NSCalendar *cal = [NSCalendar currentCalendar];
	NSUInteger units = NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit;
	NSDate *candidateDate = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)candidate];
	NSDate *nowDate = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)now];
	NSDate *dayOfCandidate = [cal dateFromComponents:[cal components:units fromDate:candidateDate]];
	NSDate *dayOfNow = [cal dateFromComponents:[cal components:units fromDate:nowDate]];
	return [cal components:NSDayCalendarUnit
					fromDate:dayOfCandidate
					  toDate:dayOfNow
					 options:0]
		.day;
}

static NSString *TGUserStatusExpectedTime(time_t timestamp) {
	static NSDateFormatter *fmt = nil;
	if (!fmt) {
		fmt = [[NSDateFormatter alloc] init];
		[fmt setDateFormat:@"HH:mm"];
	}
	return [fmt stringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]];
}

static NSString *TGUserStatusExpectedWeekday(time_t timestamp) {
	static NSDateFormatter *fmt = nil;
	if (!fmt) {
		fmt = [[NSDateFormatter alloc] init];
		[fmt setDateFormat:@"EEEE"];
	}
	return [fmt stringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]];
}

static NSString *TGUserStatusExpectedDate(time_t timestamp) {
	static NSDateFormatter *fmt = nil;
	if (!fmt) {
		fmt = [[NSDateFormatter alloc] init];
		[fmt setDateFormat:@"dd.MM.yyyy"];
	}
	return [fmt stringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)timestamp]];
}

static TGUserPresence *TGUserStatusTestPresence(NSDictionary *status) {
	return [TGUserPresence presenceForStatus:[TDUserStatus objectWithJSON:status]];
}

TGTestOutcome TGUserStatusTestEmojiBadgeCarriesScalarFields(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *sticker = [TDSticker objectWithJSON:TDFixtureJSON(@"sticker", @{ @"emoji" : @"\U0001F525"})];
	TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:12345 expires:999 giftTitle:@"Cool Gift" sticker:sticker];

	TGTestExpectEqualLongLong(&outcome, badge.customEmojiId, 12345,
			"the badge must carry the given customEmojiId verbatim");
	TGTestExpectEqualLongLong(&outcome, badge.expires, 999,
			"the badge must carry the given expiration verbatim");
	TGTestExpectTrue(&outcome, [badge.giftTitle isEqualToString:@"Cool Gift"],
			"the badge must carry the given giftTitle verbatim");
	TGTestExpectTrue(&outcome, [badge.emoji isEqualToString:@"\U0001F525"],
			"the badge's emoji must come from the sticker's emoji field");

	return outcome;
}

TGTestOutcome TGUserStatusTestEmojiBadgeNilGiftTitleAndStickerFallBackToEmptyStrings(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:1 expires:0 giftTitle:nil sticker:nil];

	TGTestExpectTrue(&outcome, [badge.giftTitle isEqualToString:@""],
			"a nil giftTitle must become an empty string, not nil or a crash");
	TGTestExpectTrue(&outcome, [badge.emoji isEqualToString:@""],
			"a nil sticker must become an empty emoji string, not crash");

	return outcome;
}

TGTestOutcome TGUserStatusTestEmojiBadgeNilStickerHasNoFileIds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:1 expires:0 giftTitle:@"" sticker:nil];

	TGTestExpectEqualLongLong(&outcome, badge.thumbFileId, 0,
			"a nil sticker must leave thumbFileId at zero");
	TGTestExpectEqualLongLong(&outcome, badge.stickerFileId, 0,
			"a nil sticker must leave stickerFileId at zero");
	TGTestExpectTrue(&outcome, badge.isTgs == NO,
			"a nil sticker must not be flagged as TGS");

	return outcome;
}

TGTestOutcome TGUserStatusTestEmojiBadgeFileIdsComeFromThumbnailAndSticker(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *sticker = [TDSticker objectWithJSON:TDFixtureJSON(@"sticker", @{
		@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @777})}),
		@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @888}),
	})];
	TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:1 expires:0 giftTitle:@"" sticker:sticker];

	TGTestExpectEqualLongLong(&outcome, badge.thumbFileId, 777,
			"the thumbnail file identifier must become thumbFileId");
	TGTestExpectEqualLongLong(&outcome, badge.stickerFileId, 888,
			"the sticker file identifier must become stickerFileId");

	return outcome;
}

TGTestOutcome TGUserStatusTestEmojiBadgeTgsFormatIsTgs(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *sticker = [TDSticker objectWithJSON:TDFixtureJSON(@"sticker", @{ @"format" : TDFixtureJSON(@"stickerFormatTgs", @{})})];
	TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:1 expires:0 giftTitle:@"" sticker:sticker];

	TGTestExpectTrue(&outcome, badge.isTgs == YES,
			"stickerFormatTgs must make the badge TGS");

	return outcome;
}

TGTestOutcome TGUserStatusTestEmojiBadgeWebmFormatIsNotTgs(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *sticker = [TDSticker objectWithJSON:TDFixtureJSON(@"sticker", @{ @"format" : TDFixtureJSON(@"stickerFormatWebm", @{})})];
	TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:1 expires:0 giftTitle:@"" sticker:sticker];

	TGTestExpectTrue(&outcome, badge.isTgs == NO,
			"stickerFormatWebm must not be flagged as TGS, only stickerFormatTgs is");

	return outcome;
}

TGTestOutcome TGUserStatusTestEmojiBadgeStaticFormatIsNotTgs(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSticker *sticker = [TDSticker objectWithJSON:TDFixtureJSON(@"sticker", @{ @"format" : TDFixtureJSON(@"stickerFormatWebp", @{})})];
	TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:1 expires:0 giftTitle:@"" sticker:sticker];

	TGTestExpectTrue(&outcome, badge.isTgs == NO,
			"stickerFormatWebp must not be flagged as TGS");

	return outcome;
}

TGTestOutcome TGUserStatusTestLastSeenNonPositiveIsLongTimeAgo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @0})).text isEqualToString:@"last seen a long time ago"],
			"a zero wasOnline timestamp must flatten to the long-time-ago fallback");
	TGTestExpectTrue(&outcome,
			[TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @-5})).text isEqualToString:@"last seen a long time ago"],
			"a negative wasOnline timestamp must flatten to the long-time-ago fallback, not crash");

	return outcome;
}

TGTestOutcome TGUserStatusTestLastSeenNowContainsTodayLabelAndTime(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	time_t now = time(NULL);
	NSString *result = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @((int32_t)now)})).text;
	NSString *expectedTime = TGUserStatusExpectedTime(now);

	TGTestExpectTrue(&outcome, [result rangeOfString:@"last seen today at "].location != NSNotFound,
			"a timestamp from right now must be reported with the today label");
	TGTestExpectTrue(&outcome, [result rangeOfString:expectedTime].location != NSNotFound,
			"a timestamp from right now must render its own HH:mm time in the output");

	return outcome;
}

TGTestOutcome TGUserStatusTestLastSeenYesterdayContainsYesterdayLabel(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	time_t now = time(NULL);
	time_t yesterday = now - 86400;
	NSInteger delta = TGUserStatusCalendarDayDelta(yesterday, now);

	if (delta == 1) {
		NSString *result = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @((int32_t)yesterday)})).text;
		TGTestExpectTrue(&outcome, [result rangeOfString:@"last seen yesterday at "].location != NSNotFound,
				"a timestamp exactly one calendar day before now must be reported with the yesterday label");
	} else {
		TGTestExpectTrue(&outcome, true,
				"skipped yesterday-label check because the calendar-day delta was not exactly 1");
	}

	return outcome;
}

TGTestOutcome TGUserStatusTestLastSeenWithinWeekUsesWeekdayName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	time_t now = time(NULL);
	time_t threeDaysAgo = now - 3 * 86400;
	NSInteger delta = TGUserStatusCalendarDayDelta(threeDaysAgo, now);

	if (delta >= 2 && delta < 7) {
		NSString *result = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @((int32_t)threeDaysAgo)})).text;
		NSString *expectedWeekday = TGUserStatusExpectedWeekday(threeDaysAgo);
		TGTestExpectTrue(&outcome, [result rangeOfString:expectedWeekday].location != NSNotFound,
				"a timestamp within the last week must be reported with its weekday name");
		TGTestExpectTrue(&outcome, [result rangeOfString:@"last seen on "].location != NSNotFound,
				"a timestamp within the last week must use the \"last seen on <weekday>\" phrasing");
	} else {
		TGTestExpectTrue(&outcome, true,
				"skipped within-week check because the calendar-day delta fell outside [2, 7)");
	}

	return outcome;
}

TGTestOutcome TGUserStatusTestLastSeenOlderThanWeekUsesDateFormat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	time_t now = time(NULL);
	time_t longAgo = now - 30 * 86400;
	NSInteger delta = TGUserStatusCalendarDayDelta(longAgo, now);

	if (delta >= 7) {
		NSString *result = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @((int32_t)longAgo)})).text;
		NSString *expectedDate = TGUserStatusExpectedDate(longAgo);
		TGTestExpectTrue(&outcome, [result rangeOfString:expectedDate].location != NSNotFound,
				"a timestamp more than a week old must be reported with the dd.MM.yyyy date");
		TGTestExpectTrue(&outcome, [result rangeOfString:@"today"].location == NSNotFound,
				"a timestamp more than a week old must not contain the today label");
		TGTestExpectTrue(&outcome, [result rangeOfString:@"yesterday"].location == NSNotFound,
				"a timestamp more than a week old must not contain the yesterday label");
	} else {
		TGTestExpectTrue(&outcome, true,
				"skipped older-than-week check because the calendar-day delta was still under 7");
	}

	return outcome;
}

TGTestOutcome TGUserStatusTestMergeOrdersThemedBeforeRecentBeforeDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSNumber *> *themed = @[ @1, @2 ];
	NSArray<NSNumber *> *recent = @[ @3, @4 ];
	NSArray<NSNumber *> *defaultIds = @[ @5, @6 ];
	NSArray<NSNumber *> *merged = TGUserStatusMergePickableEmojiIds(themed, recent, defaultIds, 40);

	NSArray<NSNumber *> *expected = @[ @1, @2, @3, @4, @5, @6 ];
	TGTestExpectTrue(&outcome, [merged isEqualToArray:expected],
			"themed ids must come first, then recent, then default, each tier's own order preserved");

	return outcome;
}

TGTestOutcome TGUserStatusTestMergeDedupesAcrossTiers(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSNumber *> *themed = @[ @1, @2 ];
	NSArray<NSNumber *> *recent = @[ @2, @3 ];
	NSArray<NSNumber *> *defaultIds = @[ @3, @1, @4 ];
	NSArray<NSNumber *> *merged = TGUserStatusMergePickableEmojiIds(themed, recent, defaultIds, 40);

	NSArray<NSNumber *> *expected = @[ @1, @2, @3, @4 ];
	TGTestExpectTrue(&outcome, [merged isEqualToArray:expected],
			"an id repeated in a later tier must not appear twice, and keeps its first tier's position");

	return outcome;
}

TGTestOutcome TGUserStatusTestMergeDropsZeroIds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSNumber *> *themed = @[ @0, @1 ];
	NSArray<NSNumber *> *recent = @[ @0 ];
	NSArray<NSNumber *> *defaultIds = @[ @0, @2 ];
	NSArray<NSNumber *> *merged = TGUserStatusMergePickableEmojiIds(themed, recent, defaultIds, 40);

	NSArray<NSNumber *> *expected = @[ @1, @2 ];
	TGTestExpectTrue(&outcome, [merged isEqualToArray:expected],
			"a zero custom_emoji_id must never be treated as a real emoji status id");

	return outcome;
}

TGTestOutcome TGUserStatusTestMergeCapsAtLimit(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray<NSNumber *> *themed = [NSMutableArray array];
	for (long long i = 1; i <= 3; i++)
		[themed addObject:@(i)];
	NSMutableArray<NSNumber *> *defaultIds = [NSMutableArray array];
	for (long long i = 100; i < 150; i++)
		[defaultIds addObject:@(i)];

	NSArray<NSNumber *> *merged = TGUserStatusMergePickableEmojiIds(themed, @[], defaultIds, 40);

	TGTestExpectEqualInteger(&outcome, merged.count, 40,
			"the merged list must stay capped at 40 even when the themed tier is folded in");
	TGTestExpectTrue(&outcome, [merged[0] isEqualToNumber:@1],
			"the cap must trim from the tail, keeping the themed tier's ids at the front");

	return outcome;
}

TGTestOutcome TGUserStatusTestMergeTreatsNilArraysAsEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSNumber *> *merged = TGUserStatusMergePickableEmojiIds(nil, nil, @[ @1 ], 40);

	NSArray<NSNumber *> *expected = @[ @1 ];
	TGTestExpectTrue(&outcome, [merged isEqualToArray:expected],
			"a nil tier must be treated as empty rather than crashing the merge");

	return outcome;
}

TGTestOutcome TGUserStatusTestPresenceForEmptyIsLongTimeAgo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGUserPresence *empty = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusEmpty", @{}));
	TGTestExpectTrue(&outcome, [empty.text isEqualToString:@"last seen a long time ago"],
			"userStatusEmpty is TDLib's defined 'long time ago' state and must read as such in every client");
	TGTestExpectTrue(&outcome, empty.isOnline == NO,
			"a status carrying no information at all cannot be reported as online");
	TGTestExpectEqualLongLong(&outcome, empty.wasOnline, 0,
			"a status carrying no information at all cannot carry a last-online timestamp");

	return outcome;
}

TGTestOutcome TGUserStatusTestPresenceForMissingAndUnknownIsEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGUserPresence *missing = [TGUserPresence presenceForStatus:nil];
	TGTestExpectTrue(&outcome, [missing.text isEqualToString:@""],
			"a missing status must not be shown as a fabricated timestamp");

	TGUserPresence *future = TGUserStatusTestPresence(@{@"@type" : @"userStatusSomethingFutureTDLibAdds"});
	TGTestExpectTrue(&outcome, [future.text isEqualToString:@""],
			"a status type this client does not yet recognize is a declared unsupported state and reads as empty text");
	TGTestExpectTrue(&outcome, future.isOnline == NO,
			"an unsupported status cannot be reported as online");

	return outcome;
}

TGTestOutcome TGUserStatusTestPresenceForLastWeekAndLastMonthAreApproximate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGUserPresence *week = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusLastWeek", @{ @"by_my_privacy_settings" : @NO}));
	TGTestExpectTrue(&outcome, [week.text isEqualToString:TGStr_LastSeen_WithinAWeek()],
			"userStatusLastWeek must read as within-a-week");
	TGTestExpectTrue(&outcome, week.isApproximate == YES,
			"userStatusLastWeek is approximate, not an exact time");

	TGUserPresence *month = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusLastMonth", @{ @"by_my_privacy_settings" : @YES}));
	TGTestExpectTrue(&outcome, [month.text isEqualToString:TGStr_LastSeen_WithinAMonth()],
			"userStatusLastMonth must read as within-a-month");
	TGTestExpectTrue(&outcome, month.isApproximate == YES && month.hiddenByMyPrivacy == YES,
			"userStatusLastMonth is approximate and carries the privacy flag");

	TGUserPresence *recently = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusRecently", @{ @"by_my_privacy_settings" : @NO}));
	TGTestExpectTrue(&outcome, [recently.text isEqualToString:TGStr_LastSeen_Lately()],
			"userStatusRecently must read as lately");

	return outcome;
}

TGTestOutcome TGUserStatusTestPresenceForOnlineIsUnaffected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGUserPresence *online = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOnline", @{ @"expires" : @0}));
	TGTestExpectTrue(&outcome, [online.text isEqualToString:@"online"],
			"userStatusOnline must keep reporting its real online text");
	TGTestExpectTrue(&outcome, online.isOnline == YES,
			"userStatusOnline must still report isOnline");

	return outcome;
}

TGTestOutcome TGUserStatusTestPresenceForOfflineCarriesWasOnline(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGUserPresence *offline = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusOffline", @{ @"was_online" : @1000000}));
	TGTestExpectEqualLongLong(&outcome, offline.wasOnline, 1000000,
			"userStatusOffline must keep carrying its real was_online timestamp");
	TGTestExpectTrue(&outcome, offline.text.length > 0,
			"userStatusOffline with a real timestamp must still produce a non-empty last-seen text");

	return outcome;
}

TGTestOutcome TGUserStatusTestPresenceForRecentlyCarriesHiddenFlag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGUserPresence *shown = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusRecently", @{ @"by_my_privacy_settings" : @NO}));
	TGUserPresence *hidden = TGUserStatusTestPresence(TDFixtureJSON(@"userStatusRecently", @{ @"by_my_privacy_settings" : @YES}));
	TGTestExpectTrue(&outcome, shown.hiddenByMyPrivacy == NO,
			"userStatusRecently must propagate by_my_privacy_settings through hiddenByMyPrivacy when false");
	TGTestExpectTrue(&outcome, hidden.hiddenByMyPrivacy == YES,
			"userStatusRecently must propagate by_my_privacy_settings through hiddenByMyPrivacy when true");

	return outcome;
}
