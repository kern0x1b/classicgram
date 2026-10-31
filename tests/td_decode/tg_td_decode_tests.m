#import "tg_td_decode_tests.h"
#import "TDFixtures.h"
#import "TDFileType.h"
#import "TDSession.h"
#import "TDSessions.h"
#import "TDStorageStatistics.h"
#import "TDStorageStatisticsByChat.h"
#import "TDStorageStatisticsFast.h"

TGTestOutcome TGTDDecodeTestStorageStatisticsFastReadsEverySize(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStorageStatisticsFast *fast = [TDStorageStatisticsFast objectWithJSON:TDFixtureJSON(@"storageStatisticsFast", @{
		@"files_size" : @(1073741824LL),
		@"file_count" : @(42),
		@"database_size" : @(8388608LL),
		@"language_pack_database_size" : @(0),
		@"log_size" : @(4096LL),
	})];

	TGTestExpectTrue(&outcome, fast != nil, "a storageStatisticsFast answer decodes into its class");
	TGTestExpectEqualLongLong(&outcome, fast.filesSize, 1073741824LL, "files size is read as an int53");
	TGTestExpectEqualInteger(&outcome, fast.fileCount, 42, "file count is read as an int32");
	TGTestExpectEqualLongLong(&outcome, fast.databaseSize, 8388608LL, "database size is read");
	TGTestExpectEqualLongLong(&outcome, fast.languagePackDatabaseSize, 0, "a zero language pack size is zero, not missing");
	TGTestExpectEqualLongLong(&outcome, fast.logSize, 4096LL, "log size is read");

	return outcome;
}

TGTestOutcome TGTDDecodeTestStorageStatisticsKeepsEveryChatIdentifierExact(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStorageStatistics *statistics = [TDStorageStatistics objectWithJSON:TDFixtureJSON(@"storageStatistics", @{
		@"size" : @(300),
		@"count" : @(3),
		@"by_chat" : @[
			TDFixtureJSON(@"storageStatisticsByChat", @{ @"chat_id" : @"9007199254740993", @"size" : @(200), @"count" : @(2), @"by_file_type" : @[]}),
			TDFixtureJSON(@"storageStatisticsByChat", @{ @"chat_id" : @"0", @"size" : @(100), @"count" : @(1), @"by_file_type" : @[]}),
		],
	})];

	TGTestExpectTrue(&outcome, statistics != nil, "a storageStatistics answer decodes into its class");
	TGTestExpectEqualInteger(&outcome, statistics.byChat.count, 2, "every chat in the answer is kept");
	TDStorageStatisticsByChat *first = statistics.byChat.firstObject;
	TGTestExpectEqualLongLong(&outcome, first.chatId, 9007199254740993LL,
			"a chat identifier that TDLib sends as a string past 2^53 is read digit for digit");
	TGTestExpectEqualLongLong(&outcome, first.size, 200, "a chat's size is read");
	TGTestExpectEqualInteger(&outcome, first.countValue, 2, "a chat's file count is read");

	return outcome;
}

TGTestOutcome TGTDDecodeTestStorageStatisticsRefusesAnotherConstructor(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TDStorageStatistics objectWithJSON:@{@"@type" : @"storageStatisticsFromAFutureLayer"}] == nil,
			"a constructor this client does not know is refused, not read as zeros");
	TGTestExpectTrue(&outcome, [TDStorageStatistics objectWithJSON:TDFixtureJSON(@"storageStatisticsFast", @{})] == nil,
			"an answer of another constructor is refused by the class it does not belong to");
	TGTestExpectTrue(&outcome, [TDStorageStatistics objectWithJSON:@"not an object"] == nil,
			"an answer that is not an object is refused");

	return outcome;
}

TGTestOutcome TGTDDecodeTestUnknownFileTypeIsAnUnknownObjectNotAGuess(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDFileType *type = [TDFileType objectWithJSON:@{@"@type" : @"fileTypeFromAFutureLayer"}];

	TGTestExpectTrue(&outcome, type != nil, "an abstract file type with an unknown constructor still decodes");
	TGTestExpectTrue(&outcome, type.isUnknown, "and it says it is unknown rather than pretending to be a known kind");
	TGTestExpectTrue(&outcome, [type.typeName isEqualToString:@"fileTypeFromAFutureLayer"],
			"and it keeps the constructor name it was sent with");
	TGTestExpectEqualInteger(&outcome, type.kind, TDFileTypeKindUnknown, "and its kind is the unknown kind");

	TDFileType *photo = [TDFileType objectWithJSON:TDFixtureJSON(@"fileTypePhoto", @{})];
	TGTestExpectEqualInteger(&outcome, photo.kind, TDFileTypeKindFileTypePhoto, "a known file type decodes to its kind");
	TGTestExpectTrue(&outcome, !photo.isUnknown, "and it is not marked unknown");

	return outcome;
}

TGTestOutcome TGTDDecodeTestSessionsReadTheIdentifierExactly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSessions *sessions = [TDSessions objectWithJSON:TDFixtureJSON(@"sessions", @{
		@"sessions" : @[
			TDFixtureJSON(@"session", @{
				@"id" : @"9007199254740993",
				@"is_current" : @YES,
				@"is_password_pending" : @NO,
				@"is_unconfirmed" : @NO,
				@"can_accept_secret_chats" : @YES,
				@"can_accept_calls" : @YES,
				@"api_id" : @(2040),
				@"application_name" : @"Telegram iOS",
				@"application_version" : @"11.0",
				@"is_official_application" : @YES,
				@"device_model" : @"iPhone 4S",
				@"platform" : @"iOS",
				@"system_version" : @"9.3.5",
				@"log_in_date" : @(1700000000),
				@"last_active_date" : @(1700000500),
				@"ip_address" : @"203.0.113.7",
				@"location" : @"Kyiv, Ukraine",
			}),
		],
		@"inactive_session_ttl_days" : @(30),
	})];

	TGTestExpectTrue(&outcome, sessions != nil, "a sessions answer decodes into its class");
	TGTestExpectEqualInteger(&outcome, sessions.sessions.count, 1, "every session in the answer is kept");
	TGTestExpectEqualInteger(&outcome, sessions.inactiveSessionTtlDays, 30, "the inactive session lifetime is read");

	TDSession *session = sessions.sessions.firstObject;
	TGTestExpectEqualLongLong(&outcome, session.identifier, 9007199254740993LL,
			"a session identifier that TDLib sends as a string past 2^53 is read digit for digit");
	TGTestExpectTrue(&outcome, session.isCurrent, "the current session is marked current");
	TGTestExpectEqualInteger(&outcome, session.apiId, 2040, "the api id is read as an int32");
	TGTestExpectTrue(&outcome, [session.applicationName isEqualToString:@"Telegram iOS"], "the application name is read");
	TGTestExpectTrue(&outcome, [session.ipAddress isEqualToString:@"203.0.113.7"], "the ip address is read");
	TGTestExpectTrue(&outcome, session.canAcceptCalls, "a boolean field is read as a boolean");

	return outcome;
}
