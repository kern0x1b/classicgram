#import "tg_translation_answer_tests.h"
#import "../../src/Wire/Message/TGMessageModel.h"
#import "../support/tg_client_test_double.h"
#import "TDAnswer.h"
#import "TDError.h"
#import "TDLanguagePackInfo.h"
#import "TDSpeechRecognitionResult.h"
#import "TDMessage.h"
#import "TGClient+Translation.h"
#import "TGDecodeFault.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGResultIsError.h"

static BOOL TGTAWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static NSString *TGTAOldString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSDictionary *TGTAOldDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSDictionary *TGTAOldTranscript(id raw) {
	NSDictionary *r = TGTAOldDict(raw);
	NSString *type = TGTAOldString(r[@"@type"]);
	if ([type isEqualToString:@"speechRecognitionResultText"])
		return @{@"state" : @"text",
			@"text" : TGTAOldString(r[@"text"]),
			@"error" : @""};
	if ([type isEqualToString:@"speechRecognitionResultPending"])
		return @{@"state" : @"pending",
			@"text" : TGTAOldString(r[@"partial_text"]),
			@"error" : @""};
	if ([type isEqualToString:@"speechRecognitionResultError"]) {
		NSString *message = TGTAOldString(TGTAOldDict(r[@"error"])[@"message"]);
		return @{@"state" : @"error",
			@"text" : @"",
			@"error" : message.length ? message : TGStr_Message_AudioTranscription_ErrorEmpty()};
	}
	return nil;
}

static NSDictionary *TGTAOldNoteOfMessage(NSDictionary *message) {
	NSDictionary *content = TGTAOldDict(TGTAOldDict(message)[@"content"]);
	NSDictionary *note = TGTAOldDict(content[@"voice_note"]);
	if (!note)
		note = TGTAOldDict(content[@"video_note"]);
	return note;
}

static NSString *TGTAOldEntityKind(id typeName) {
	NSString *name = [typeName isKindOfClass:NSString.class] ? typeName : @"";
	return [name hasPrefix:@"textEntityType"] ? [name substringFromIndex:14] : name;
}

static NSArray *TGTAOldEntities(id raw) {
	if (![raw isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray *out = [NSMutableArray array];
	for (id item in (NSArray *)raw) {
		if (![item isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *entity = item;
		NSDictionary *type = [entity[@"type"] isKindOfClass:NSDictionary.class]
			? entity[@"type"]
			: nil;
		NSString *kind = TGTAOldEntityKind(type[@"@type"]);
		if (!kind.length)
			continue;
		[out addObject:@{
			@"kind" : kind,
			@"offset" : entity[@"offset"] ?: @0,
			@"length" : entity[@"length"] ?: @0,
			@"url" : [type[@"url"] isKindOfClass:NSString.class]
				? type[@"url"]
				: @"",
			@"userId" : type[@"user_id"] ?: @0,
			@"language" : [type[@"language"] isKindOfClass:NSString.class]
				? type[@"language"]
				: @"",
			@"timestamp" : type[@"media_timestamp"] ?: type[@"unix_time"] ?: @0,
			@"customEmojiId" : @([type[@"custom_emoji_id"] longLongValue]),
		}];
	}
	return out;
}

static NSString *TGTAOldErrorMessage(NSDictionary *result) {
	if (!TGResultIsError(result))
		return nil;
	id message = [result isKindOfClass:NSDictionary.class] ? result[@"message"] : nil;
	return [message isKindOfClass:NSString.class] ? message : TGStr_TDLib_RequestFailed();
}

static NSDictionary *TGTAUI(id text, id entities, id error) {
	return @{
		@"text" : text ?: [NSNull null],
		@"entities" : entities ?: [NSNull null],
		@"error" : error ?: [NSNull null],
	};
}

static NSDictionary *TGTAOldTranslateText(NSDictionary *result) {
	if (TGResultIsError(result))
		return TGTAUI(nil, nil, TGTAOldErrorMessage(result));
	NSString *text = TGTAOldString(result[@"text"]);
	NSArray *entities = TGTAOldEntities(result[@"entities"]);
	return TGTAUI(text.length ? text : nil, entities, @"");
}

static NSDictionary *TGTAOldTranscriptOfMessage(NSDictionary *message) {
	if (TGResultIsError(message))
		return nil;
	NSDictionary *note = TGTAOldNoteOfMessage(message);
	return note ? TGTAOldTranscript(note[@"speech_recognition_result"]) : nil;
}

static NSArray *TGTATypedEntitiesJSON(void) {
	NSArray *types = @[
		@{@"@type" : @"textEntityTypeMention"},
		@{@"@type" : @"textEntityTypeHashtag"},
		@{@"@type" : @"textEntityTypeCashtag"},
		@{@"@type" : @"textEntityTypeBotCommand"},
		@{@"@type" : @"textEntityTypeUrl"},
		@{@"@type" : @"textEntityTypeEmailAddress"},
		@{@"@type" : @"textEntityTypePhoneNumber"},
		@{@"@type" : @"textEntityTypeBankCardNumber"},
		@{@"@type" : @"textEntityTypeBold"},
		@{@"@type" : @"textEntityTypeItalic"},
		@{@"@type" : @"textEntityTypeUnderline"},
		@{@"@type" : @"textEntityTypeStrikethrough"},
		@{@"@type" : @"textEntityTypeSpoiler"},
		@{@"@type" : @"textEntityTypeCode"},
		@{@"@type" : @"textEntityTypePre"},
		@{@"@type" : @"textEntityTypePreCode", @"language" : @"objc"},
		@{@"@type" : @"textEntityTypeBlockQuote"},
		@{@"@type" : @"textEntityTypeExpandableBlockQuote"},
		@{@"@type" : @"textEntityTypeTextUrl", @"url" : @"https://example.org/"},
		@{@"@type" : @"textEntityTypeMentionName", @"user_id" : @1001},
		@{@"@type" : @"textEntityTypeCustomEmoji", @"custom_emoji_id" : @"5368324170671202286"},
		@{@"@type" : @"textEntityTypeMediaTimestamp", @"media_timestamp" : @42},
		@{@"@type" : @"textEntityTypeDateTime", @"unix_time" : @1700000000},
	];
	NSMutableArray *entities = [NSMutableArray array];
	NSInteger offset = 2;
	for (NSDictionary *type in types) {
		[entities addObject:@{@"@type" : @"textEntity", @"offset" : @(offset), @"length" : @3, @"type" : type}];
		offset += 4;
	}
	return entities;
}

static NSDictionary *TGTATranslateTextAnswer(NSArray *entities) {
	return @{@"@type" : @"formattedText", @"text" : @"Hallo Welt", @"entities" : entities};
}

static NSDictionary *TGTAPackJSON(NSString *identifier, NSDictionary *extra) {
	NSMutableDictionary *pack = [@{@"@type" : @"languagePackInfo"} mutableCopy];
	if (identifier)
		pack[@"id"] = identifier;
	[pack addEntriesFromDictionary:extra];
	return pack;
}

static NSDictionary *TGTARemotePacks(void) {
	return @{@"@type" : @"localizationTargetInfo", @"language_packs" : @[
		TGTAPackJSON(@"ru", @{@"name" : @"Russian", @"native_name" : @"Русский", @"base_language_pack_id" : @"",
			@"plural_code" : @"ru", @"is_official" : @YES, @"is_rtl" : @NO, @"is_beta" : @NO, @"is_installed" : @YES,
			@"total_string_count" : @1000, @"translated_string_count" : @900, @"local_string_count" : @10,
			@"translation_url" : @"https://translations.example/ru"}),
		TGTAPackJSON(nil, @{@"native_name" : @"Missing id, must be skipped"}),
		TGTAPackJSON(@"de", @{@"native_name" : @"Deutsch"}),
		TGTAPackJSON(@"xx", @{}),
	]};
}

static NSDictionary *TGTALocalPacks(void) {
	return @{@"@type" : @"localizationTargetInfo", @"language_packs" : @[
		TGTAPackJSON(@"fr", @{@"name" : @"French", @"is_installed" : @YES}),
	]};
}

static NSDictionary *TGTAEmptyPacks(void) {
	return @{@"@type" : @"localizationTargetInfo", @"language_packs" : @[]};
}

static NSDictionary *TGTAOptionAnswer(NSString *value) {
	return @{@"@type" : @"optionValueString", @"value" : value};
}

static NSDictionary *TGTAErrorAnswer(NSString *message) {
	return @{@"@type" : @"error", @"code" : @400, @"message" : message};
}

static void TGTAAnswerRaw(TGClient *client, NSUInteger index, NSDictionary *answer) {
	void (^raw)(NSDictionary *) = client.tgTestSentCompletions[index];
	raw(answer);
}

static NSDictionary *TGTADriveTranslateText(NSDictionary *answer) {
	TGClient *client = [[TGClient alloc] init];
	__block NSDictionary *ui = nil;
	[client translateText:@"Hallo" entities:nil toLanguage:@"de" tone:nil
		completion:^(NSString *text, NSArray *entities, NSString *error) {
			ui = TGTAUI(text, entities, error);
		}];
	TGTAAnswerRaw(client, 0, answer);
	TGTAWait(^BOOL{ return ui != nil; });
	return ui;
}

static NSDictionary *TGTADriveLanguagePacks(NSDictionary *remote, NSDictionary *local, NSDictionary *option) {
	TGClient *client = [[TGClient alloc] init];
	__block NSDictionary *ui = nil;
	[client languagePacksWithCompletion:^(NSArray *packs, NSString *current, BOOL failed) {
		ui = @{@"packs" : packs, @"current" : current, @"failed" : @(failed)};
	}];
	TGTAAnswerRaw(client, 0, remote);
	TGTAWait(^BOOL{ return client.tgTestSentRequests.count >= 2; });
	NSDictionary *second = client.tgTestSentRequests[1];
	if ([second[@"@type"] isEqualToString:@"getLocalizationTargetInfo"]) {
		TGTAAnswerRaw(client, 1, local);
		TGTAWait(^BOOL{ return client.tgTestSentRequests.count >= 3; });
	}
	TGTAAnswerRaw(client, client.tgTestSentRequests.count - 1, option);
	return ui;
}

static NSDictionary *TGTADriveLanguageStrings(NSDictionary *answer) {
	TGClient *client = [[TGClient alloc] init];
	__block NSDictionary *strings = nil;
	__block BOOL done = NO;
	[client languagePackStrings:@"de" keys:nil completion:^(NSDictionary *out) {
		strings = out;
		done = YES;
	}];
	TGTAAnswerRaw(client, 0, answer);
	TGTAWait(^BOOL { return done; });
	return strings;
}

static NSString *TGTAStateOfTranscript(TDSpeechRecognitionResult *transcript) {
	switch (transcript.kind) {
		case TDSpeechRecognitionResultKindSpeechRecognitionResultText:
			return @"text";
		case TDSpeechRecognitionResultKindSpeechRecognitionResultPending:
			return @"pending";
		default:
			return @"error";
	}
}

static NSDictionary *TGTADriveTranscript(NSDictionary *message) {
	TGClient *client = [[TGClient alloc] init];
	__block id ui = nil;
	[client speechTranscriptForMessage:77 inChat:1001 completion:^(TDSpeechRecognitionResult *transcript) {
		ui = transcript ? @{@"state" : TGTAStateOfTranscript(transcript),
			@"text" : TGTranscriptText(transcript),
			@"error" : TGTranscriptErrorText(transcript)}
						: [NSNull null];
	}];
	TGTAAnswerRaw(client, 0, message);
	TGTAWait(^BOOL{ return ui != nil; });
	return ui;
}

static NSDictionary *TGTAMessageWithContent(NSDictionary *content) {
	return @{@"@type" : @"message", @"id" : @77, @"content" : content};
}

static NSDictionary *TGTAVoiceMessage(NSDictionary *speech) {
	NSMutableDictionary *note = [@{@"@type" : @"voiceNote"} mutableCopy];
	if (speech)
		note[@"speech_recognition_result"] = speech;
	return TGTAMessageWithContent(@{@"@type" : @"messageVoiceNote", @"voice_note" : note});
}

static NSDictionary *TGTAVideoMessage(NSDictionary *speech) {
	NSMutableDictionary *note = [@{@"@type" : @"videoNote"} mutableCopy];
	if (speech)
		note[@"speech_recognition_result"] = speech;
	return TGTAMessageWithContent(@{@"@type" : @"messageVideoNote", @"video_note" : note});
}

static NSDictionary *TGTASpeechText(NSString *text) {
	return @{@"@type" : @"speechRecognitionResultText", @"text" : text};
}

static NSDictionary *TGTASpeechPending(NSString *partial) {
	return @{@"@type" : @"speechRecognitionResultPending", @"partial_text" : partial};
}

static NSDictionary *TGTASpeechError(NSString *message) {
	NSMutableDictionary *error = [@{@"@type" : @"error", @"code" : @5} mutableCopy];
	if (message)
		error[@"message"] = message;
	return @{@"@type" : @"speechRecognitionResultError", @"error" : error};
}

TGTestOutcome TGTranslationAnswerTestTranslateTextMatchesTheOldParserForEveryEntityKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *wire = TGTATypedEntitiesJSON();
	NSDictionary *answer = TGTATranslateTextAnswer(wire);
	NSDictionary *actual = TGTADriveTranslateText(answer);
	NSArray *expected = [TDFormattedText objectWithJSON:answer].entities;

	TGTestExpectEqualInteger(&outcome, [actual[@"entities"] count], (NSInteger)expected.count,
			"every entity TDLib decodes must reach the UI as a typed entity, with none dropped on the way");
	TGTestExpectTrue(&outcome, [[actual[@"entities"] valueForKey:@"rawJSON"] isEqualToArray:[expected valueForKey:@"rawJSON"]],
			"each typed entity must carry exactly the wire payload TDLib sent, so no field is lost on the way to the UI");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestMalformedEntityFailsTheTranslationExplicitly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	[TGDecodeFault clear];
	NSDictionary *answer = TGTATranslateTextAnswer(@[@"not an entity"]);
	NSDictionary *actual = TGTADriveTranslateText(answer);

	TGTestExpectTrue(&outcome, actual[@"text"] == [NSNull null] && actual[@"entities"] == [NSNull null],
			"one malformed entity fails the whole translation: no text and no entities reach the UI");
	TGTestExpectTrue(&outcome, [actual[@"error"] isEqualToString:@"TDFormattedText.entities[0] expected object, got string"],
			"the UI receives the decoder's message as the translation error");
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 1,
			"the malformed translation is recorded as one decode fault");
	[TGDecodeFault clear];

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestTranslateTextErrorMatchesTheOldParser(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *answer = TGTAErrorAnswer(@"Text is too long");
	NSDictionary *actual = TGTADriveTranslateText(answer);

	TGTestExpectTrue(&outcome, [actual isEqualToDictionary:TGTAOldTranslateText(answer)],
			"a TDLib error reaches the UI with its own message and no text");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestTranslateTextErrorWithoutMessageMatchesTheOldParser(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *answer = @{@"@type" : @"error", @"code" : @400};
	NSDictionary *actual = TGTADriveTranslateText(answer);

	TGTestExpectTrue(&outcome, [actual isEqualToDictionary:TGTAOldTranslateText(answer)],
			"an error without a message reaches the UI with the localized request-failed text");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestTranslateTextEmptyErrorMessageIsTheDocumentedDifference(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *answer = TGTAErrorAnswer(@"");
	NSDictionary *actual = TGTADriveTranslateText(answer);

	TGTestExpectTrue(&outcome, [TGTAOldTranslateText(answer)[@"error"] isEqualToString:@""],
			"the old parser handed an empty error message to the UI as an empty string");
	TGTestExpectTrue(&outcome, [actual[@"error"] isEqualToString:TGStr_TDLib_RequestFailed()],
			"the typed path falls back to the localized request-failed text, as it already does for a missing message");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestTranslateTextMismatchedAnswerIsTheDocumentedDifference(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *answer = @{@"@type" : @"ok"};
	NSDictionary *actual = TGTADriveTranslateText(answer);

	TGTestExpectTrue(&outcome, [TGTAOldTranslateText(answer)[@"error"] isEqualToString:@""],
			"the old parser took an answer of another type as an empty success");
	TGTestExpectTrue(&outcome, [actual[@"text"] isEqual:[NSNull null]] && [actual[@"entities"] isEqual:[NSNull null]],
			"the typed path reports a mismatched answer without a text or entities");
	TGTestExpectTrue(&outcome, [actual[@"error"] isEqualToString:@"TDFormattedText expected @type formattedText, got ok"],
			"the typed path reports the mismatched answer as an error that names the type it expected and the type it carried");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksWithRemotePacks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *actual = TGTADriveLanguagePacks(TGTARemotePacks(), TGTALocalPacks(), TGTAOptionAnswer(@"de"));
	NSArray<TDLanguagePackInfo *> *packs = actual[@"packs"];

	TGTestExpectEqualInteger(&outcome, packs.count, 3,
		"packs without an id are dropped, and entries that are not packs are skipped");
	TGTestExpectTrue(&outcome, [packs[0].identifier isEqualToString:@"ru"] && [packs[1].identifier isEqualToString:@"de"] && [packs[2].identifier isEqualToString:@"xx"],
		"the remaining packs keep their order");
	TGTestExpectTrue(&outcome, [packs[0].name isEqualToString:@"Russian"] && [packs[0].nativeName isEqualToString:@"Русский"],
		"a pack keeps its English name and its own native name apart");
	TGTestExpectTrue(&outcome, packs[0].isOfficial && packs[0].isInstalled && !packs[0].isRtl,
		"a pack carries its official, installed and rtl flags");
	TGTestExpectEqualInteger(&outcome, (NSInteger)packs[0].totalStringCount, 1000,
		"a pack carries its total string count");
	TGTestExpectTrue(&outcome, [actual[@"current"] isEqualToString:@"de"],
		"the current language is the one the option names");
	TGTestExpectTrue(&outcome, ![actual[@"failed"] boolValue],
		"a valid remote answer is not a failure");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePackEntryThatIsNotAPackIsAFault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	[TGDecodeFault clear];
	NSDictionary *remote = @{@"@type" : @"localizationTargetInfo", @"language_packs" : @[TGTAPackJSON(@"ru", @{}), @"not a pack"]};
	TGTADriveLanguagePacks(remote, TGTALocalPacks(), TGTAOptionAnswer(@"fr"));
	NSArray<TGDecodeFaultRecord *> *faults = [TGDecodeFault recentFaults];

	TGTestExpectEqualInteger(&outcome, faults.count, 1,
		"a remote list with an entry that is not a pack is recorded as one decode fault");
	TGTestExpectTrue(&outcome, faults.count == 1 && [faults.firstObject.typeName isEqualToString:@"TDLocalizationTargetInfo"] &&
		faults.firstObject.source == TGDecodeSourceAnswer,
		"the fault names the answer source and the class the remote list was decoded as");
	[TGDecodeFault clear];

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksWithOnlyLocalPacks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *actual = TGTADriveLanguagePacks(TGTAEmptyPacks(), TGTALocalPacks(), TGTAOptionAnswer(@""));
	NSArray<TDLanguagePackInfo *> *packs = actual[@"packs"];

	TGTestExpectEqualInteger(&outcome, packs.count, 1,
		"when the remote list is empty the local packs reach the UI");
	TGTestExpectTrue(&outcome, [packs[0].identifier isEqualToString:@"fr"] && packs[0].isInstalled,
		"a local pack keeps its id and its installed flag");
	TGTestExpectTrue(&outcome, [actual[@"current"] isEqualToString:@"en"],
		"an empty current language defaults to English");
	TGTestExpectTrue(&outcome, ![actual[@"failed"] boolValue],
		"a usable local list is not a failure");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksFailedWhenBothRequestsFail(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *actual = TGTADriveLanguagePacks(TGTAErrorAnswer(@"offline"), TGTAErrorAnswer(@"no local database"), TGTAOptionAnswer(@"en"));

	TGTestExpectEqualInteger(&outcome, [actual[@"packs"] count], 0,
		"two failed requests reach the UI with no packs");
	TGTestExpectTrue(&outcome, [actual[@"failed"] boolValue], "the failed flag is set when both requests fail");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksEmptyWithoutFailureWhenNeitherHasPacks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *actual = TGTADriveLanguagePacks(TGTAEmptyPacks(), TGTAEmptyPacks(), TGTAOptionAnswer(@"en"));

	TGTestExpectEqualInteger(&outcome, [actual[@"packs"] count], 0,
		"two empty answers reach the UI with no packs");
	TGTestExpectTrue(&outcome, ![actual[@"failed"] boolValue], "an empty but valid answer is not a failure");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksMismatchedRemoteCountsAsFailure(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *actual = TGTADriveLanguagePacks(@{@"@type" : @"ok"}, TGTAEmptyPacks(), TGTAOptionAnswer(@"en"));

	TGTestExpectTrue(&outcome, [actual[@"failed"] boolValue],
		"a remote answer of another type is a failed request, not an empty list");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePackStringsKeepOrdinaryAndPluralForms(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *strings = TGTADriveLanguageStrings(@{@"@type" : @"languagePackStrings",
		@"strings" : @[
			@{@"@type" : @"languagePackString",
				@"key" : @"cancel",
				@"value" : @{@"@type" : @"languagePackStringValueOrdinary", @"value" : @"Abbrechen"}},
			@{@"@type" : @"languagePackString",
				@"key" : @"messages",
				@"value" : @{@"@type" : @"languagePackStringValuePluralized", @"one_value" : @"%d message", @"other_value" : @"%d messages"}},
			@{@"@type" : @"languagePackString",
				@"key" : @"deleted",
				@"value" : @{@"@type" : @"languagePackStringValueDeleted"}},
		]});
	NSDictionary *plural = strings[@"messages"];

	TGTestExpectEqualInteger(&outcome, strings.count, 2,
		"a string whose value is deleted is left out of the strings");
	TGTestExpectTrue(&outcome, [strings[@"cancel"] isEqualToString:@"Abbrechen"],
		"an ordinary value reaches the UI as its plain string");
	TGTestExpectTrue(&outcome, [plural[@"one"] isEqualToString:@"%d message"] && [plural[@"other"] isEqualToString:@"%d messages"],
		"a pluralized value keeps its present forms under their plural keys");
	TGTestExpectTrue(&outcome, plural[@"few"] == nil,
		"a plural form that was not supplied is absent from the dictionary");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestTranscriptMatchesTheOldParserForEveryResult(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *messages = @[
		TGTAVoiceMessage(TGTASpeechText(@"hello there")),
		TGTAVoiceMessage(TGTASpeechPending(@"hel")),
		TGTAVoiceMessage(TGTASpeechError(@"Too noisy")),
		TGTAVoiceMessage(TGTASpeechError(nil)),
		TGTAVideoMessage(TGTASpeechText(@"from a video note")),
		TGTAVideoMessage(TGTASpeechError(@"")),
	];
	for (NSDictionary *message in messages) {
		NSDictionary *expected = TGTAOldTranscriptOfMessage(message);
		id actual = TGTADriveTranscript(message);
		TGTestExpectTrue(&outcome, [actual isEqualToDictionary:expected],
				"a transcript reaches the UI with the state, text and error the old parser gave it");
	}

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestTranscriptIsNilWithoutASpeechResult(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *textMessage = TGTAMessageWithContent(@{@"@type" : @"messageText"});
	NSDictionary *voiceWithoutResult = TGTAVoiceMessage(nil);

	TGTestExpectTrue(&outcome, [TGTADriveTranscript(textMessage) isEqual:[NSNull null]],
			"a message without a voice or video note has no transcript");
	TGTestExpectTrue(&outcome, [TGTADriveTranscript(voiceWithoutResult) isEqual:[NSNull null]],
			"a voice note without a speech result has no transcript");
	TGTestExpectTrue(&outcome, [TGTADriveTranscript(TGTAErrorAnswer(@"gone")) isEqual:[NSNull null]],
			"a failed getMessage has no transcript");

	return outcome;
}
