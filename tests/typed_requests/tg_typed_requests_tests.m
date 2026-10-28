#import "tg_typed_requests_tests.h"
#import <Foundation/Foundation.h>
#import "../support/tg_client_test_double.h"
#import "TGClient+Translation.h"
#import "TGFlattenTranslation.h"

typedef NSArray *(*TGTypedRequestsCapture)(void);

typedef struct {
	const char *site;
	NSDictionary *(*legacy)(void);
	TGTypedRequestsCapture capture;
	NSUInteger index;
} TGTypedRequestsCase;

static TGClient *TGTypedRequestsNewClient(void) {
	return [[TGClient alloc] init];
}

static NSString *TGTypedRequestsText(void) {
	return @"Hello brave new world, ask @anna about code";
}

static NSArray *TGTypedRequestsEntityFixture(void) {
	return @[
		@{@"@type" : @"textEntity", @"offset" : @0, @"length" : @5,
			@"type" : @{@"@type" : @"textEntityTypeBold"}},
		@{@"@type" : @"textEntity", @"offset" : @7, @"length" : @5,
			@"type" : @{@"@type" : @"textEntityTypeTextUrl", @"url" : @"https://example.org/"}},
		@{@"@type" : @"textEntity", @"offset" : @13, @"length" : @2,
			@"type" : @{@"@type" : @"textEntityTypeCustomEmoji", @"custom_emoji_id" : @"5368324170671202286"}},
		@{@"@type" : @"textEntity", @"offset" : @16, @"length" : @3,
			@"type" : @{@"@type" : @"textEntityTypeMentionName", @"user_id" : @1001}},
		@{@"@type" : @"textEntity", @"offset" : @20, @"length" : @4,
			@"type" : @{@"@type" : @"textEntityTypePreCode", @"language" : @"objc"}},
	];
}

static NSDictionary *TGTypedRequestsLegacyTranslateMessageText(void) {
	int64_t messageId = 77;
	int64_t chatId = 1001;
	NSString *languageCode = @"de";
	NSString *tone = @"casual";
	return @{
		@"@type" : @"translateMessageText",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
		@"to_language_code" : languageCode.length ? languageCode : @"en",
		@"tone" : tone ?: @"",
	};
}

static NSDictionary *TGTypedRequestsLegacyTranslateMessageTextDefaults(void) {
	int64_t messageId = 77;
	int64_t chatId = 1001;
	NSString *languageCode = @"";
	NSString *tone = nil;
	return @{
		@"@type" : @"translateMessageText",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
		@"to_language_code" : languageCode.length ? languageCode : @"en",
		@"tone" : tone ?: @"",
	};
}

static NSDictionary *TGTypedRequestsLegacyTranslateText(void) {
	NSString *text = TGTypedRequestsText();
	NSArray *entities = TGTypedRequestsEntityFixture();
	NSString *languageCode = @"ru";
	NSString *tone = @"formal";
	return @{
		@"@type" : @"translateText",
		@"text" : @{@"@type" : @"formattedText", @"text" : text ?: @"", @"entities" : entities ?: @[]},
		@"to_language_code" : languageCode.length ? languageCode : @"en",
		@"tone" : tone ?: @"",
	};
}

static NSDictionary *TGTypedRequestsLegacyTranslateTextWithoutEntities(void) {
	NSString *text = TGTypedRequestsText();
	NSArray *entities = nil;
	NSString *languageCode = @"";
	NSString *tone = nil;
	return @{
		@"@type" : @"translateText",
		@"text" : @{@"@type" : @"formattedText", @"text" : text ?: @"", @"entities" : entities ?: @[]},
		@"to_language_code" : languageCode.length ? languageCode : @"en",
		@"tone" : tone ?: @"",
	};
}

static NSDictionary *TGTypedRequestsLegacyToggleChatTranslatable(void) {
	int64_t chatId = -1001234567890LL;
	BOOL translatable = YES;
	return @{
		@"@type" : @"toggleChatIsTranslatable",
		@"chat_id" : @(chatId),
		@"is_translatable" : @(translatable),
	};
}

static NSDictionary *TGTypedRequestsLegacyToggleChatNotTranslatable(void) {
	int64_t chatId = -1001234567890LL;
	BOOL translatable = NO;
	return @{
		@"@type" : @"toggleChatIsTranslatable",
		@"chat_id" : @(chatId),
		@"is_translatable" : @(translatable),
	};
}

static NSDictionary *TGTypedRequestsLegacyLocalizationTargetRemote(void) {
	return @{@"@type" : @"getLocalizationTargetInfo",
		@"only_local" : @NO};
}

static NSDictionary *TGTypedRequestsLegacyLocalizationTargetLocal(void) {
	return @{@"@type" : @"getLocalizationTargetInfo",
		@"only_local" : @YES};
}

static NSDictionary *TGTypedRequestsLegacyGetOption(void) {
	return @{@"@type" : @"getOption",
		@"name" : @"language_pack_id"};
}

static NSDictionary *TGTypedRequestsLegacySynchronizeLanguagePack(void) {
	NSString *packId = @"de";
	return @{@"@type" : @"synchronizeLanguagePack",
		@"language_pack_id" : packId};
}

static NSDictionary *TGTypedRequestsLegacyLanguagePackStrings(void) {
	NSString *packId = @"de";
	NSMutableArray *wanted = [NSMutableArray arrayWithObjects:@"lang_name", @"cancel", nil];
	return @{@"@type" : @"getLanguagePackStrings",
		@"language_pack_id" : packId,
		@"keys" : wanted};
}

static NSDictionary *TGTypedRequestsLegacyLanguagePackStringsWithoutKeys(void) {
	NSString *packId = @"de";
	NSMutableArray *wanted = [NSMutableArray array];
	return @{@"@type" : @"getLanguagePackStrings",
		@"language_pack_id" : packId,
		@"keys" : wanted};
}

static NSDictionary *TGTypedRequestsLegacyDeleteLanguagePack(void) {
	NSString *packId = @"de";
	return @{@"@type" : @"deleteLanguagePack",
		@"language_pack_id" : packId};
}

static NSDictionary *TGTypedRequestsLegacyGetLanguagePackInfo(void) {
	NSString *packId = @"de";
	return @{@"@type" : @"getLanguagePackInfo",
		@"language_pack_id" : packId};
}

static NSDictionary *TGTypedRequestsLegacyAddCustomServerLanguagePack(void) {
	NSString *packId = @"de";
	return @{@"@type" : @"addCustomServerLanguagePack",
		@"language_pack_id" : packId};
}

static NSDictionary *TGTypedRequestsLegacyGetMessage(void) {
	int64_t chatId = 1001;
	int64_t messageId = 77;
	return @{@"@type" : @"getMessage",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)};
}

static NSDictionary *TGTypedRequestsLegacyRateSpeechRecognition(void) {
	int64_t chatId = 1001;
	int64_t messageId = 77;
	BOOL good = YES;
	return @{@"@type" : @"rateSpeechRecognition",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
		@"is_good" : @(good)};
}

static NSDictionary *TGTypedRequestsLegacyRateSpeechRecognitionNotGood(void) {
	int64_t chatId = 1001;
	int64_t messageId = 77;
	BOOL good = NO;
	return @{@"@type" : @"rateSpeechRecognition",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
		@"is_good" : @(good)};
}

static NSArray *TGTypedRequestsSentByTranslateMessageText(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client translateMessage:77 inChat:1001 toLanguage:@"de" tone:@"casual" completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByTranslateMessageTextDefaults(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client translateMessage:77 inChat:1001 toLanguage:@"" tone:nil completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByTranslateText(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client translateText:TGTypedRequestsText() entities:TGTypedRequestsEntityFixture() toLanguage:@"ru" tone:@"formal" completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByTranslateTextWithoutEntities(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client translateText:TGTypedRequestsText() entities:nil toLanguage:@"" tone:nil completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByToggleChatTranslatable(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client setChat:-1001234567890LL translatable:YES completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByToggleChatNotTranslatable(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client setChat:-1001234567890LL translatable:NO completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByLanguagePacks(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client languagePacksWithCompletion:^(NSArray *packs, NSString *current, BOOL failed) {
	}];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsAwaitSent(TGClient *client, NSUInteger count) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (client.tgTestSentRequests.count < count && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByLanguagePacksAfterEmptyRemote(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client languagePacksWithCompletion:^(NSArray *packs, NSString *current, BOOL failed) {
	}];
	void (^remote)(NSDictionary *) = client.tgTestSentCompletions[0];
	remote(@{@"@type" : @"localizationTargetInfo", @"language_packs" : @[]});
	return TGTypedRequestsAwaitSent(client, 2);
}

static NSArray *TGTypedRequestsSentByLanguagePacksAfterRemotePacks(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client languagePacksWithCompletion:^(NSArray *packs, NSString *current, BOOL failed) {
	}];
	void (^remote)(NSDictionary *) = client.tgTestSentCompletions[0];
	remote(@{@"@type" : @"localizationTargetInfo",
		@"language_packs" : @[@{@"@type" : @"languagePackInfo", @"id" : @"de", @"name" : @"Deutsch"}]});
	return TGTypedRequestsAwaitSent(client, 2);
}

static NSArray *TGTypedRequestsSentBySynchronizeLanguagePack(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client synchronizeLanguagePack:@"de"];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByLanguagePackStrings(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client languagePackStrings:@"de" keys:@[@"lang_name", @7, @"cancel"] completion:^(NSDictionary *strings) {
	}];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByLanguagePackStringsWithoutKeys(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client languagePackStrings:@"de" keys:@[] completion:^(NSDictionary *strings) {
	}];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByDeleteLanguagePack(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client deleteLanguagePack:@"de" completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByLanguagePackInfo(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client languagePackInfoForId:@"de" completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByAddCustomServerLanguagePack(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client addCustomServerLanguagePack:@"de" completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentBySpeechTranscript(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client speechTranscriptForMessage:77 inChat:1001 completion:nil];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByRateSpeechRecognition(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client rateSpeechRecognitionForMessage:77 inChat:1001 good:YES];
	return client.tgTestSentRequests;
}

static NSArray *TGTypedRequestsSentByRateSpeechRecognitionNotGood(void) {
	TGClient *client = TGTypedRequestsNewClient();
	[client rateSpeechRecognitionForMessage:77 inChat:1001 good:NO];
	return client.tgTestSentRequests;
}

static const TGTypedRequestsCase kTGTypedRequestsCases[] = {
	{"translateMessageText", TGTypedRequestsLegacyTranslateMessageText, TGTypedRequestsSentByTranslateMessageText, 0},
	{"translateMessageText with an empty language and no tone", TGTypedRequestsLegacyTranslateMessageTextDefaults, TGTypedRequestsSentByTranslateMessageTextDefaults, 0},
	{"translateText", TGTypedRequestsLegacyTranslateText, TGTypedRequestsSentByTranslateText, 0},
	{"translateText without entities", TGTypedRequestsLegacyTranslateTextWithoutEntities, TGTypedRequestsSentByTranslateTextWithoutEntities, 0},
	{"toggleChatIsTranslatable on", TGTypedRequestsLegacyToggleChatTranslatable, TGTypedRequestsSentByToggleChatTranslatable, 0},
	{"toggleChatIsTranslatable off", TGTypedRequestsLegacyToggleChatNotTranslatable, TGTypedRequestsSentByToggleChatNotTranslatable, 0},
	{"getLocalizationTargetInfo only_local NO", TGTypedRequestsLegacyLocalizationTargetRemote, TGTypedRequestsSentByLanguagePacks, 0},
	{"getLocalizationTargetInfo only_local YES", TGTypedRequestsLegacyLocalizationTargetLocal, TGTypedRequestsSentByLanguagePacksAfterEmptyRemote, 1},
	{"getOption language_pack_id", TGTypedRequestsLegacyGetOption, TGTypedRequestsSentByLanguagePacksAfterRemotePacks, 1},
	{"synchronizeLanguagePack", TGTypedRequestsLegacySynchronizeLanguagePack, TGTypedRequestsSentBySynchronizeLanguagePack, 0},
	{"getLanguagePackStrings", TGTypedRequestsLegacyLanguagePackStrings, TGTypedRequestsSentByLanguagePackStrings, 0},
	{"getLanguagePackStrings without keys", TGTypedRequestsLegacyLanguagePackStringsWithoutKeys, TGTypedRequestsSentByLanguagePackStringsWithoutKeys, 0},
	{"deleteLanguagePack", TGTypedRequestsLegacyDeleteLanguagePack, TGTypedRequestsSentByDeleteLanguagePack, 0},
	{"getLanguagePackInfo", TGTypedRequestsLegacyGetLanguagePackInfo, TGTypedRequestsSentByLanguagePackInfo, 0},
	{"addCustomServerLanguagePack", TGTypedRequestsLegacyAddCustomServerLanguagePack, TGTypedRequestsSentByAddCustomServerLanguagePack, 0},
	{"getMessage", TGTypedRequestsLegacyGetMessage, TGTypedRequestsSentBySpeechTranscript, 0},
	{"rateSpeechRecognition good", TGTypedRequestsLegacyRateSpeechRecognition, TGTypedRequestsSentByRateSpeechRecognition, 0},
	{"rateSpeechRecognition not good", TGTypedRequestsLegacyRateSpeechRecognitionNotGood, TGTypedRequestsSentByRateSpeechRecognitionNotGood, 0},
};

TGTestOutcome TGTypedRequestsTestEveryMigratedSiteSendsItsLegacyDictionary(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	size_t caseCount = sizeof(kTGTypedRequestsCases) / sizeof(kTGTypedRequestsCases[0]);
	for (size_t i = 0; i < caseCount; i++) {
		const TGTypedRequestsCase *testCase = &kTGTypedRequestsCases[i];
		NSArray *sent = testCase->capture();
		NSDictionary *legacy = testCase->legacy();
		NSDictionary *typed = sent.count > testCase->index ? sent[testCase->index] : nil;
		BOOL matches = [typed isEqualToDictionary:legacy];
		if (!matches)
			fprintf(stdout, "       %s sent %s, the legacy code sent %s\n", testCase->site,
					[[typed description] UTF8String], [[legacy description] UTF8String]);
		TGTestExpectTrue(&outcome, matches, "a migrated site must send the dictionary the legacy code sent");
		TGTestExpectEqualInteger(&outcome, sent.count, testCase->index + 1,
				"a migrated site must send no request beyond the one the legacy code sent");
	}

	return outcome;
}

TGTestOutcome TGTypedRequestsTestMissingEntityOffsetIsSentAsItsDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = TGTypedRequestsNewClient();
	NSArray *entities = @[@{@"@type" : @"textEntity", @"length" : @3,
		@"type" : @{@"@type" : @"textEntityTypeBold"}}];
	[client translateText:TGTypedRequestsText() entities:entities toLanguage:@"en" tone:@"" completion:nil];
	NSDictionary *entity = client.tgTestSentRequests.firstObject[@"text"][@"entities"][0];

	TGTestExpectTrue(&outcome, [entity[@"offset"] isEqualToNumber:@0],
			"an entity without an offset must be sent with the TDLib default offset 0");
	TGTestExpectTrue(&outcome, [entity[@"length"] isEqualToNumber:@3],
			"an entity without an offset must keep the length it was given");
	TGTestExpectTrue(&outcome, [entity[@"type"] isEqualToDictionary:@{@"@type" : @"textEntityTypeBold"}],
			"an entity without an offset must keep its type");

	return outcome;
}

TGTestOutcome TGTypedRequestsTestNonEntityItemsAreDropped(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = TGTypedRequestsNewClient();
	NSArray *entities = @[@"junk",
		@{@"@type" : @"textEntity", @"offset" : @1, @"length" : @2,
			@"type" : @{@"@type" : @"textEntityTypeBold"}}];
	[client translateText:TGTypedRequestsText() entities:entities toLanguage:@"en" tone:@"" completion:nil];
	NSArray *sent = client.tgTestSentRequests.firstObject[@"text"][@"entities"];

	TGTestExpectEqualInteger(&outcome, sent.count, 1,
			"an item that is not a textEntity must not be forwarded to TDLib");
	TGTestExpectTrue(&outcome, [sent.firstObject[@"offset"] isEqualToNumber:@1],
			"the textEntity after the dropped item must still be sent");

	return outcome;
}

TGTestOutcome TGTypedRequestsTestCustomEmojiNumberIsSentAsDecimalString(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	int64_t customEmojiId = 5368324170671202286LL;
	TGClient *client = TGTypedRequestsNewClient();
	NSArray *entities = @[@{@"@type" : @"textEntity", @"offset" : @0, @"length" : @2,
		@"type" : @{@"@type" : @"textEntityTypeCustomEmoji", @"custom_emoji_id" : @(customEmojiId)}}];
	[client translateText:TGTypedRequestsText() entities:entities toLanguage:@"en" tone:@"" completion:nil];
	id sentId = client.tgTestSentRequests.firstObject[@"text"][@"entities"][0][@"type"][@"custom_emoji_id"];

	NSString *normalised = [@(customEmojiId) stringValue];
	TGTestExpectTrue(&outcome, [sentId isKindOfClass:NSString.class] && [sentId isEqualToString:normalised],
			"an int64 sent as a number must be written as its decimal string, which TDLib accepts");

	return outcome;
}
