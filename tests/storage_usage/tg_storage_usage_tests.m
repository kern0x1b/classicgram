#import "tg_storage_usage_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Storage/TGStorageUsage.h"
#import "../../src/Utilities/TGStorageKindName.h"
#import "TDFileType.h"
#import "TGStrings.h"
#import "TDStorageStatistics.h"
#import "TDStorageStatisticsByChat.h"

static TDStorageStatistics *TGStorageUsageTestStatistics(void) {
	return [TDStorageStatistics objectWithJSON:TDFixtureJSON(@"storageStatistics", @{
		@"size" : @(900),
		@"count" : @(7),
		@"by_chat" : @[
			TDFixtureJSON(@"storageStatisticsByChat", @{
				@"chat_id" : @"-1001234567890",
				@"size" : @(500),
				@"count" : @(4),
				@"by_file_type" : @[
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypePhoto", @{}), @"size" : @(300), @"count" : @(3)}),
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypeVideo", @{}), @"size" : @(200), @"count" : @(1)}),
				],
			}),
			TDFixtureJSON(@"storageStatisticsByChat", @{
				@"chat_id" : @"0",
				@"size" : @(300),
				@"count" : @(2),
				@"by_file_type" : @[
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"file_type" : TDFixtureJSON(@"fileTypePhoto", @{}), @"size" : @(100), @"count" : @(1)}),
					TDFixtureJSON(@"storageStatisticsByFileType", @{ @"size" : @(200), @"count" : @(1)}),
				],
			}),
			TDFixtureJSON(@"storageStatisticsByChat", @{
				@"chat_id" : @"77",
				@"size" : @(0),
				@"count" : @(0),
				@"by_file_type" : @[],
			}),
		],
	})];
}

TGTestOutcome TGStorageUsageTestNamesEveryFileTypeTheSchemaHas(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *names = @[
		@"fileTypeAnimation", @"fileTypeAudio", @"fileTypeDocument", @"fileTypeLivePhotoVideo",
		@"fileTypeNone", @"fileTypeNotificationSound", @"fileTypePhoto", @"fileTypePhotoStory",
		@"fileTypeProfilePhoto", @"fileTypeSecret", @"fileTypeSecretThumbnail", @"fileTypeSecure",
		@"fileTypeSelfDestructingLivePhotoVideo", @"fileTypeSelfDestructingPhoto", @"fileTypeSelfDestructingVideo",
		@"fileTypeSelfDestructingVideoNote", @"fileTypeSelfDestructingVoiceNote", @"fileTypeSticker",
		@"fileTypeThumbnail", @"fileTypeVideo", @"fileTypeVideoNote", @"fileTypeVideoStory",
		@"fileTypeVoiceNote", @"fileTypeWallpaper", @"fileTypeUnknown",
	];
	for (NSString *name in names) {
		TDFileType *type = [TDFileType objectWithJSON:@{@"@type" : name}];
		TGTestExpectTrue(&outcome, type != nil && !type.isUnknown && [[type class] tdTypeName] isEqualToString:name],
				"a file type the schema has is named by its own constructor");
	}

	TGTestExpectTrue(&outcome, [TGStorageFileTypeTitle(TDFileTypeKindUnknown) isEqualToString:TGStr_Storage_OtherFiles()],
			"a file type this client cannot name is counted under the unknown category");

	return outcome;
}

TGTestOutcome TGStorageUsageTestSizesAddUpAcrossChats(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *sizes = TGStorageSizesByFileTypeAcrossChats(TGStorageUsageTestStatistics().byChat);

	TGTestExpectEqualLongLong(&outcome, [sizes[@(TDFileTypeKindFileTypePhoto)][@"size"] longLongValue], 400,
			"a file type's size is summed over every chat that holds it");
	TGTestExpectEqualInteger(&outcome, [sizes[@(TDFileTypeKindFileTypePhoto)][@"count"] integerValue], 4,
			"a file type's count is summed over every chat that holds it");
	TGTestExpectEqualLongLong(&outcome, [sizes[@(TDFileTypeKindFileTypeVideo)][@"size"] longLongValue], 200,
			"a file type held by one chat keeps its size");
	TGTestExpectEqualLongLong(&outcome, [sizes[@(TDFileTypeKindUnknown)][@"size"] longLongValue], 200,
			"bytes whose file type is missing are kept under the unknown category, not dropped");
	TGTestExpectEqualInteger(&outcome, sizes.count, 3, "no file type appears that no chat holds");

	return outcome;
}

TGTestOutcome TGStorageUsageTestLargestChatsAreSortedAndCapped(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *chats = TGStorageLargestChats(TGStorageUsageTestStatistics().byChat, 2);

	TGTestExpectEqualInteger(&outcome, chats.count, 2, "the list is capped at the limit");
	TGTestExpectEqualLongLong(&outcome, [chats[0] chatId], -1001234567890LL, "the largest chat comes first");
	TGTestExpectEqualLongLong(&outcome, [chats[1] chatId], 0, "the chatless bucket comes second by size");

	NSArray *all = TGStorageLargestChats(TGStorageUsageTestStatistics().byChat, 24);
	TGTestExpectEqualInteger(&outcome, all.count, 2, "a chat with nothing cached is left out");

	return outcome;
}

TGTestOutcome TGStorageUsageTestAChatAbsentFromByChatHasNoCachedFiles(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStorageStatistics *statistics = TGStorageUsageTestStatistics();

	TGTestExpectEqualLongLong(&outcome, TGStorageChatUsageBytes(statistics, 555), 0,
			"a chat the statistics do not list has no cached files, which is zero bytes");
	TGTestExpectEqualInteger(&outcome, TGStorageChatUsageFiles(statistics, 555), 0,
			"and zero files");
	TGTestExpectEqualInteger(&outcome, TGStorageSizesByFileTypeAcrossChats(@[]).count, 0,
			"so it has no file type rows, and the screen says there is no cached media");
	TGTestExpectEqualLongLong(&outcome, TGStorageChatUsageBytes(statistics, -1001234567890LL), 500,
			"while a chat that is listed keeps its own size");

	return outcome;
}

TGTestOutcome TGStorageUsageTestChatUsageFindsOnlyThatChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStorageStatistics *statistics = TGStorageUsageTestStatistics();

	TGTestExpectEqualLongLong(&outcome, TGStorageChatUsage(statistics, -1001234567890LL).size, 500,
			"a chat's usage is the entry for that chat");
	TGTestExpectEqualLongLong(&outcome, TGStorageChatUsage(statistics, 0).size, 300,
			"the chatless bucket is found by its zero identifier");
	TGTestExpectTrue(&outcome, TGStorageChatUsage(statistics, 555) == nil,
			"a chat the statistics do not list has no usage");

	return outcome;
}
