#import "tg_storage_clearing_tests.h"
#import "TDFixtures.h"
#import "../../src/Utilities/TGStorageClearing.h"
#import "TDStorageStatistics.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"

TGTestOutcome TGStorageClearingTestFreedBytesSumsEveryFileTypeAcrossEveryChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStorageStatistics *statistics = [TDStorageStatistics objectWithJSON:TDFixtureJSON(@"storageStatistics", @{
		@"size" : @(15000),
		@"count" : @(15),
		@"by_chat" : @[
			TDFixtureJSON(@"storageStatisticsByChat", @{
				@"chat_id" : @"1",
				@"size" : @(3000),
				@"count" : @(4),
				@"by_file_type" : @[
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypePhoto", @{}), @"size" : @(1000), @"count" : @(2)}),
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypeVideo", @{}), @"size" : @(2000), @"count" : @(1)}),
				],
			}),
			TDFixtureJSON(@"storageStatisticsByChat", @{
				@"chat_id" : @"2",
				@"size" : @(3000),
				@"count" : @(3),
				@"by_file_type" : @[
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypeDocument", @{}), @"size" : @(3000), @"count" : @(3)}),
				],
			}),
			TDFixtureJSON(@"storageStatisticsByChat", @{
				@"chat_id" : @"3",
				@"size" : @(9000),
				@"count" : @(8),
				@"by_file_type" : @[
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypeAudio", @{}), @"size" : @(4000), @"count" : @(1)}),
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypeSticker", @{}), @"size" : @(5000), @"count" : @(7)}),
				],
			}),
		],
	})];

	TGTestExpectEqualLongLong(&outcome, TGStorageFreedBytes(statistics), 15000,
			"the freed byte total must sum every by_file_type entry across every by_chat entry");

	return outcome;
}

TGTestOutcome TGStorageClearingTestFreedBytesIsZeroWithoutChats(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStorageStatistics *statistics = [TDStorageStatistics objectWithJSON:TDFixtureJSON(@"storageStatistics", @{
		@"size" : @(0),
		@"count" : @(0),
		@"by_chat" : @[],
	})];

	TGTestExpectEqualLongLong(&outcome, TGStorageFreedBytes(statistics), 0,
			"a clear that removed nothing reports a statistics list with no chats, which frees zero bytes");

	return outcome;
}

TGTestOutcome TGStorageClearingTestEveryFileTypeKindBuildsItsOwnObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSInteger raw = TDFileTypeKindFileTypeAnimation; raw <= TDFileTypeKindFileTypeWallpaper; raw++) {
		TDFileType *type = TGStorageFileTypeObject((TDFileTypeKind)raw);
		TGTestExpectTrue(&outcome, type != nil && type.kind == (TDFileTypeKind)raw,
				"every file type the schema has is built as an object of its own kind");
	}
	TGTestExpectTrue(&outcome, TGStorageFileTypeObject(TDFileTypeKindUnknown) == nil,
			"a kind this client cannot name builds no object, so nothing is sent for it");

	return outcome;
}

TGTestOutcome TGStorageClearingTestUserMediaIsTheSevenUserMediaTypes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *expected = @[
		@(TDFileTypeKindFileTypePhoto), @(TDFileTypeKindFileTypeVideo), @(TDFileTypeKindFileTypeDocument),
		@(TDFileTypeKindFileTypeAudio), @(TDFileTypeKindFileTypeVoiceNote), @(TDFileTypeKindFileTypeVideoNote),
		@(TDFileTypeKindFileTypeAnimation),
	];
	NSMutableArray *kinds = [NSMutableArray array];
	for (TDFileType *type in TGStorageUserMediaFileTypes())
		[kinds addObject:@(type.kind)];

	TGTestExpectTrue(&outcome, [kinds isEqualToArray:expected],
			"the default clear and the cache policy cover photos, videos, documents, audio, voice and video messages, and animations, in that order");

	return outcome;
}

TGTestOutcome TGStorageClearingTestAllFileTypesAddsTheFourCacheOnlyTypes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *expected = @[
		@(TDFileTypeKindFileTypePhoto), @(TDFileTypeKindFileTypeVideo), @(TDFileTypeKindFileTypeDocument),
		@(TDFileTypeKindFileTypeAudio), @(TDFileTypeKindFileTypeVoiceNote), @(TDFileTypeKindFileTypeVideoNote),
		@(TDFileTypeKindFileTypeAnimation), @(TDFileTypeKindFileTypeSticker), @(TDFileTypeKindFileTypeWallpaper),
		@(TDFileTypeKindFileTypeThumbnail), @(TDFileTypeKindFileTypeProfilePhoto),
	];
	NSMutableArray *kinds = [NSMutableArray array];
	for (TDFileType *type in TGStorageAllFileTypes())
		[kinds addObject:@(type.kind)];

	TGTestExpectTrue(&outcome, [kinds isEqualToArray:expected],
			"a full clear covers the user media types plus stickers, wallpapers, thumbnails and profile photos");

	return outcome;
}

TGTestOutcome TGStorageClearingTestAFailedClearIsNeverNothingToClear(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = [TDError objectWithJSON:TDFixtureJSON(@"error", @{ @"code" : @(400), @"message" : @"Bad Request"})];
	NSString *failure = TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish());

	TGTestExpectTrue(&outcome, [TGStorageClearResultText(0, error) isEqualToString:failure],
			"a failed clear that freed nothing reports the failure, not nothing to clear");
	TGTestExpectTrue(&outcome, [TGStorageClearResultText(4096, error) isEqualToString:failure],
			"a failed clear reports the failure even when some bytes were reported with it");
	TGTestExpectTrue(&outcome, [TGStorageClearResultText(0, nil) isEqualToString:TGStr_Storage_NothingToClear()],
			"nothing to clear is reported only when TDLib freed zero bytes without an error");
	NSString *success = TGStorageClearResultText(4096, nil);
	TGTestExpectTrue(&outcome, ![success isEqualToString:TGStr_Storage_NothingToClear()] && ![success isEqualToString:failure],
			"bytes freed without an error are reported as the success text");

	return outcome;
}
