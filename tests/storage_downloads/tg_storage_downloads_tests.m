#import "tg_storage_downloads_tests.h"
#import "TDFixtures.h"

#import "../../src/Screens/Storage/TGStorageDownloadEntry.h"
#import "../../src/Screens/Storage/TGStorageDownloadsText.h"
#import "../../src/Utilities/TGByteFormat.h"
#import "TDDownloadedFileCounts.h"
#import "TDFileDownload.h"
#import "TDFoundFileDownloads.h"
#import "TGStrings.h"

static NSDictionary *TGStorageDownloadsTestFile(int32_t fileId, long long size, long long downloaded) {
	return TDFixtureJSON(@"file", @{
		@"id" : @(fileId),
		@"size" : @(size),
		@"expected_size" : @(size),
		@"local" : TDFixtureJSON(@"localFile", @{ @"downloaded_size" : @(downloaded)}),
	});
}

static NSDictionary *TGStorageDownloadsTestMessage(NSDictionary *content) {
	return TDFixtureJSON(@"message", @{ @"id" : @(1), @"chat_id" : @(-1001), @"content" : content});
}

static NSDictionary *TGStorageDownloadsTestDocumentMessage(NSString *fileName, NSDictionary *file) {
	return TGStorageDownloadsTestMessage(TDFixtureJSON(@"messageDocument", @{
		@"document" : TDFixtureJSON(@"document", @{ @"file_name" : fileName, @"document" : file}),
	}));
}

static NSDictionary *TGStorageDownloadsTestDownload(int32_t fileId, NSDictionary *message, long long completeDate, BOOL paused) {
	return TDFixtureJSON(@"fileDownload", @{
		@"file_id" : @(fileId),
		@"message" : message,
		@"add_date" : @(1000),
		@"complete_date" : @(completeDate),
		@"is_paused" : @(paused),
	});
}

static TGStorageDownloadEntry *TGStorageDownloadsTestEntry(NSDictionary *download) {
	return [TGStorageDownloadEntry entryWithDownload:[TDFileDownload objectWithJSON:download]];
}

TGTestOutcome TGStorageDownloadsTestDecodesTheDownloadList(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFoundFileDownloads *found = [TDFoundFileDownloads objectWithJSON:TDFixtureJSON(@"foundFileDownloads", @{
		@"total_counts" : TDFixtureJSON(@"downloadedFileCounts", @{
			@"active_count" : @(2),
			@"paused_count" : @(1),
			@"completed_count" : @(4),
		}),
		@"files" : @[
			TGStorageDownloadsTestDownload(42,
				TGStorageDownloadsTestDocumentMessage(@"report.pdf", TGStorageDownloadsTestFile(42, 1000, 250)), 0, YES),
		],
		@"next_offset" : @"",
	})];

	TGTestExpectTrue(&outcome, found != nil, "a foundFileDownloads answer decodes into its class");
	TGTestExpectEqualInteger(&outcome, found.totalCounts.activeCount, 2, "the active count is read");
	TGTestExpectEqualInteger(&outcome, found.totalCounts.pausedCount, 1, "the paused count is read");
	TGTestExpectEqualInteger(&outcome, found.totalCounts.completedCount, 4, "the completed count is read");
	TGTestExpectEqualInteger(&outcome, found.files.count, 1, "every download in the answer is kept");
	TDFileDownload *download = found.files.firstObject;
	TGTestExpectEqualInteger(&outcome, download.fileId, 42, "a download's file identifier is read");
	TGTestExpectTrue(&outcome, download.isPaused, "and so is whether the download is paused");
	TGTestExpectTrue(&outcome, found.nextOffset.length == 0, "an empty next offset means there is no further page");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestDocumentIsNamedByItsFile(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageDownloadEntry *entry = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"report.pdf", TGStorageDownloadsTestFile(42, 1000, 250)), 0, NO));

	TGTestExpectTrue(&outcome, [entry.name isEqualToString:@"report.pdf"], "a document is named by its file name");
	TGTestExpectEqualLongLong(&outcome, entry.size.longLongValue, 1000, "its size is the size of its file");
	TGTestExpectEqualLongLong(&outcome, entry.downloaded.longLongValue, 250,
			"and what has arrived is the downloaded part of its local file");
	TGTestExpectTrue(&outcome, !entry.isComplete, "a download with no complete date is not complete");
	TGTestExpectTrue(&outcome, !entry.isPaused, "and one that is not paused says so");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestAudioFallsBackToItsTitle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageDownloadEntry *entry = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(7,
			TGStorageDownloadsTestMessage(TDFixtureJSON(@"messageAudio", @{
				@"audio" : TDFixtureJSON(@"audio", @{
					@"file_name" : @"",
					@"title" : @"Song",
					@"audio" : TGStorageDownloadsTestFile(7, 500, 0),
				}),
			})), 0, NO));

	TGTestExpectTrue(&outcome, [entry.name isEqualToString:@"Song"],
			"an audio with no file name is named by its title");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestPhotoFileIsFoundAmongItsSizes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *photo = TGStorageDownloadsTestMessage(TDFixtureJSON(@"messagePhoto", @{
		@"photo" : TDFixtureJSON(@"photo", @{
			@"sizes" : @[
				TDFixtureJSON(@"photoSize", @{ @"type" : @"s", @"photo" : TGStorageDownloadsTestFile(7, 100, 0), @"width" : @(90), @"height" : @(90)}),
				TDFixtureJSON(@"photoSize", @{ @"type" : @"x", @"photo" : TGStorageDownloadsTestFile(42, 9000, 4500), @"width" : @(800), @"height" : @(800)}),
			],
		}),
	}));
	TGStorageDownloadEntry *entry = TGStorageDownloadsTestEntry(TGStorageDownloadsTestDownload(42, photo, 0, NO));

	TGTestExpectTrue(&outcome, entry.name == nil, "a photo has no file name of its own");
	TGTestExpectEqualLongLong(&outcome, entry.size.longLongValue, 9000,
			"the download is sized by the size of the photo it names, not the first one");
	TGTestExpectEqualLongLong(&outcome, entry.downloaded.longLongValue, 4500,
			"and its progress is read from that same size");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestAFileNotInTheMessageIsUnsized(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageDownloadEntry *entry = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"report.pdf", TGStorageDownloadsTestFile(99, 1000, 0)), 0, NO));

	TGTestExpectTrue(&outcome, entry.size == nil,
			"a download whose file is not in its message has no size, not zero");
	TGTestExpectTrue(&outcome, entry.downloaded == nil,
			"and no progress either");
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:entry] isEqualToString:TGStr_Settings_ValueUnavailable()],
			"its detail says the size is unavailable");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestAnUnlistedContentNamesNothing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageDownloadEntry *entry = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestMessage(TDFixtureJSON(@"messageText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello", @"entities" : @[]}),
			})), 0, NO));

	TGTestExpectTrue(&outcome, entry.name == nil, "a message that is not a file has no name");
	TGTestExpectTrue(&outcome, entry.size == nil, "and no size");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestCompletedEntryReportsItsSize(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageDownloadEntry *entry = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"report.pdf", TGStorageDownloadsTestFile(42, 1000, 1000)),
			1700000000, NO));

	TGTestExpectTrue(&outcome, entry.isComplete, "a download with a complete date is complete");
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:entry] isEqualToString:TGMediaFormatBytes(1000)],
			"and a complete download with a known size is described by that size");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestTitleFallsBackToSuggestedThenTheKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageDownloadEntry *unnamed = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestMessage(TDFixtureJSON(@"messageText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello", @"entities" : @[]}),
			})), 0, NO));
	TGStorageDownloadEntry *named = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(43,
			TGStorageDownloadsTestDocumentMessage(@"report.pdf", TGStorageDownloadsTestFile(43, 1000, 0)), 0, NO));

	TGTestExpectTrue(&outcome,
			[[TGStorageDownloadsText titleForEntry:unnamed suggestedNames:@{@(42) : @"suggested.bin"}] isEqualToString:@"suggested.bin"],
			"a download with no name of its own is titled by the name the system suggests");
	TGTestExpectTrue(&outcome,
			[[TGStorageDownloadsText titleForEntry:unnamed suggestedNames:@{}] isEqualToString:TGStr_Settings_ValueUnavailable()],
			"and with no suggestion and no kind of file it has no name, so the title is unavailable");
	TGTestExpectTrue(&outcome,
			[[TGStorageDownloadsText titleForEntry:named suggestedNames:@{@(43) : @"suggested.bin"}] isEqualToString:@"report.pdf"],
			"a download with a name keeps its name over any suggestion");

	TGStorageDownloadEntry *photo = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(44,
			TGStorageDownloadsTestMessage(TDFixtureJSON(@"messagePhoto", @{
				@"photo" : TDFixtureJSON(@"photo", @{ @"sizes" : @[
					TDFixtureJSON(@"photoSize", @{ @"type" : @"x", @"photo" : TGStorageDownloadsTestFile(44, 900, 0), @"width" : @(80), @"height" : @(80)}),
				]}),
			})), 0, NO));
	TGTestExpectTrue(&outcome,
			[[TGStorageDownloadsText titleForEntry:photo suggestedNames:@{}] isEqualToString:TGStr_Message_Photo()],
			"an unnamed photo is titled by the official word for a photo, not by an invented name");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestDetailReadsProgressCompletionAndPause(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStorageDownloadEntry *complete = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"a.bin", TGStorageDownloadsTestFile(42, 2048, 2048)), 1700000000, NO));
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:complete] isEqualToString:@"2 KB"],
			"a finished download shows its size alone, no progress");

	TGStorageDownloadEntry *completeUnsized = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestMessage(TDFixtureJSON(@"messageText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello", @"entities" : @[]}),
			})), 1700000000, NO));
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:completeUnsized] isEqualToString:@"Downloaded"],
			"a finished download of unknown size says so in words");

	TGStorageDownloadEntry *running = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"a.bin", TGStorageDownloadsTestFile(42, 2048, 1024)), 0, NO));
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:running] isEqualToString:@"1 KB of 2 KB"],
			"a running download reads as done-of-total");

	TGStorageDownloadEntry *paused = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"a.bin", TGStorageDownloadsTestFile(42, 2048, 1024)), 0, YES));
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:paused] isEqualToString:@"paused, 1 KB of 2 KB"],
			"a paused download keeps its progress and says it is paused");

	TGStorageDownloadEntry *unsized = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"a.bin", TGStorageDownloadsTestFile(42, 0, 512)), 0, NO));
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:unsized] isEqualToString:@"512 B"],
			"a download whose size is unknown shows only what has arrived, because size 0 means unknown");

	TGStorageDownloadEntry *approximate = TGStorageDownloadsTestEntry(
		TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"a.bin", TDFixtureJSON(@"file", @{
				@"id" : @(42),
				@"size" : @(0),
				@"expected_size" : @(4096),
				@"local" : TDFixtureJSON(@"localFile", @{ @"downloaded_size" : @(1024)}),
			})), 0, NO));
	TGTestExpectTrue(&outcome, [[TGStorageDownloadsText detailForEntry:approximate] isEqualToString:@"1 KB of 4 KB"],
			"a download whose exact size is unknown is measured against its expected size");

	return outcome;
}

TGTestOutcome TGStorageDownloadsTestListMembershipDecidesTheReload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *entries = @[
		TGStorageDownloadsTestEntry(TGStorageDownloadsTestDownload(41,
			TGStorageDownloadsTestDocumentMessage(@"a.pdf", TGStorageDownloadsTestFile(41, 1, 0)), 0, NO)),
		TGStorageDownloadsTestEntry(TGStorageDownloadsTestDownload(42,
			TGStorageDownloadsTestDocumentMessage(@"b.pdf", TGStorageDownloadsTestFile(42, 1, 0)), 0, NO)),
	];

	TGTestExpectTrue(&outcome, TGStorageDownloadsListShowsFileId(entries, 42),
			"a file the list shows makes the screen reload");
	TGTestExpectTrue(&outcome, !TGStorageDownloadsListShowsFileId(entries, 77),
			"a file the list does not show must not, or every photo downloading in a chat "
			"would reload this screen");
	TGTestExpectTrue(&outcome, !TGStorageDownloadsListShowsFileId(entries, 0),
			"and neither does a file with no id at all");
	TGTestExpectTrue(&outcome, !TGStorageDownloadsListShowsFileId(nil, 42),
			"an empty screen shows no file");

	return outcome;
}
