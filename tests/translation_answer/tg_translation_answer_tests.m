#import "tg_translation_answer_tests.h"
#import "../support/tg_client_test_double.h"
#import "TDAnswer.h"
#import "TDError.h"
#import "TDLocalizationTargetInfo.h"
#import "TDMessage.h"
#import "TGClient+Translation.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGLocalization.h"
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

static NSNumber *TGTAOldNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : @(0);
}

static NSArray *TGTAOldArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSDictionary *TGTAOldDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSDictionary *TGTAOldPack(id raw) {
	NSDictionary *p = TGTAOldDict(raw);
	if (!TGTAOldString(p[@"id"]).length)
		return nil;
	NSString *name = TGTAOldString(p[@"name"]);
	if (!name.length)
		name = TGTAOldString(p[@"native_name"]);
	if (!name.length)
		name = TGTAOldString(p[@"id"]);
	NSString *nativeName = TGTAOldString(p[@"native_name"]);
	if (!nativeName.length)
		nativeName = name;
	return @{
		@"id" : TGTAOldString(p[@"id"]),
		@"name" : name,
		@"nativeName" : nativeName,
		@"baseId" : TGTAOldString(p[@"base_language_pack_id"]),
		@"pluralCode" : TGTAOldString(p[@"plural_code"]),
		@"official" : @([p[@"is_official"] boolValue]),
		@"rtl" : @([p[@"is_rtl"] boolValue]),
		@"beta" : @([p[@"is_beta"] boolValue]),
		@"installed" : @([p[@"is_installed"] boolValue]),
		@"totalStrings" : TGTAOldNumber(p[@"total_string_count"]),
		@"translatedStrings" : TGTAOldNumber(p[@"translated_string_count"]),
		@"localStrings" : TGTAOldNumber(p[@"local_string_count"]),
		@"translationUrl" : TGTAOldString(p[@"translation_url"]),
	};
}

static NSArray *TGTAOldPacks(NSDictionary *target) {
	NSArray *raw = TGTAOldArray(TGTAOldDict(target)[@"language_packs"]);
	NSMutableArray *out = [NSMutableArray array];
	for (id item in raw) {
		NSDictionary *pack = TGTAOldPack(item);
		if (pack)
			[out addObject:pack];
	}
	return out;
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
			@"error" : message.length ? message : TGL(@"Message.AudioTranscription.ErrorEmpty", @"No speech was recognised.")};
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
	return [message isKindOfClass:NSString.class] ? message : TGL(@"TDLib.RequestFailed", @"request failed");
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

static NSDictionary *TGTAOldLanguagePacks(NSDictionary *remote, NSDictionary *local, NSDictionary *option) {
	NSArray *packs = TGTAOldPacks(remote);
	BOOL failed = NO;
	if (!packs.count) {
		BOOL remoteFailed = TGResultIsError(remote);
		NSArray *localPacks = TGTAOldPacks(local);
		packs = localPacks;
		failed = localPacks.count ? NO : remoteFailed || TGResultIsError(local);
	}
	NSString *current = TGTAOldString(TGTAOldDict(option)[@"value"]);
	if (!current.length)
		current = @"en";
	return @{@"packs" : packs ?: @[], @"current" : current, @"failed" : @(failed)};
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
		@{@"@type" : @"textEntityTypeSomethingTdlibAddedLater"},
	];
	NSMutableArray *entities = [NSMutableArray array];
	[entities addObject:@"not an entity"];
	[entities addObject:@{@"@type" : @"textEntity", @"offset" : @0, @"length" : @1}];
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
		@"not a pack",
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

static NSDictionary *TGTADriveTranscript(NSDictionary *message) {
	TGClient *client = [[TGClient alloc] init];
	__block id ui = nil;
	[client speechTranscriptForMessage:77 inChat:1001 completion:^(NSDictionary *transcript) {
		ui = transcript ?: [NSNull null];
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

	NSDictionary *answer = TGTATranslateTextAnswer(TGTATypedEntitiesJSON());
	NSDictionary *expected = TGTAOldTranslateText(answer);
	NSDictionary *actual = TGTADriveTranslateText(answer);

	TGTestExpectTrue(&outcome, [actual isEqualToDictionary:expected],
			"the translated text, entities and empty error reach the UI as the old parser handed them");
	TGTestExpectEqualInteger(&outcome, [actual[@"entities"] count], 24,
			"all 23 known entity kinds and one unknown kind survive, the non-entity and the untyped item are dropped");
	TGTestExpectTrue(&outcome, [actual[@"entities"] isEqualToArray:expected[@"entities"]],
			"each entity's kind name, offsets and payload fields match the old flattening");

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
	TGTestExpectTrue(&outcome, [actual[@"error"] isEqualToString:TGL(@"TDLib.RequestFailed", @"request failed")],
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
	TGTestExpectTrue(&outcome, [actual[@"error"] isEqualToString:@"unexpected answer ok"],
			"the typed path reports the mismatched answer as an error that names its type");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksMatchTheOldParserWhenRemoteHasPacks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *option = TGTAOptionAnswer(@"de");
	NSDictionary *actual = TGTADriveLanguagePacks(TGTARemotePacks(), TGTALocalPacks(), option);
	NSDictionary *expected = TGTAOldLanguagePacks(TGTARemotePacks(), TGTALocalPacks(), option);

	TGTestExpectTrue(&outcome, [actual isEqualToDictionary:expected],
			"the remote packs, the current language and the failed flag reach the UI as the old parser handed them");
	TGTestExpectEqualInteger(&outcome, [actual[@"packs"] count], 3,
			"packs without an id are dropped, and names fall back to the native name and then the id");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksMatchTheOldParserWhenOnlyLocalHasPacks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *option = TGTAOptionAnswer(@"");
	NSDictionary *actual = TGTADriveLanguagePacks(TGTAEmptyPacks(), TGTALocalPacks(), option);
	NSDictionary *expected = TGTAOldLanguagePacks(TGTAEmptyPacks(), TGTALocalPacks(), option);

	TGTestExpectTrue(&outcome, [actual isEqualToDictionary:expected],
			"when the remote list is empty the local packs reach the UI, and an empty current language reads as English");
	TGTestExpectTrue(&outcome, [actual[@"current"] isEqualToString:@"en"], "the current language defaults to English");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksFailedWhenBothRequestsFail(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *remote = TGTAErrorAnswer(@"offline");
	NSDictionary *local = TGTAErrorAnswer(@"no local database");
	NSDictionary *option = TGTAOptionAnswer(@"en");
	NSDictionary *actual = TGTADriveLanguagePacks(remote, local, option);

	TGTestExpectTrue(&outcome, [actual isEqualToDictionary:TGTAOldLanguagePacks(remote, local, option)],
			"two failed requests reach the UI as a failure with no packs");
	TGTestExpectTrue(&outcome, [actual[@"failed"] boolValue], "the failed flag is set when both requests fail");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksEmptyWithoutFailureWhenNeitherHasPacks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *option = TGTAOptionAnswer(@"en");
	NSDictionary *actual = TGTADriveLanguagePacks(TGTAEmptyPacks(), TGTAEmptyPacks(), option);

	TGTestExpectTrue(&outcome, [actual isEqualToDictionary:TGTAOldLanguagePacks(TGTAEmptyPacks(), TGTAEmptyPacks(), option)],
			"two empty answers reach the UI as no packs and no failure");
	TGTestExpectTrue(&outcome, ![actual[@"failed"] boolValue], "an empty but valid answer is not a failure");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestLanguagePacksMismatchedRemoteIsTheDocumentedDifference(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *remote = @{@"@type" : @"ok"};
	NSDictionary *option = TGTAOptionAnswer(@"en");
	NSDictionary *actual = TGTADriveLanguagePacks(remote, TGTAEmptyPacks(), option);

	TGTestExpectTrue(&outcome, ![TGTAOldLanguagePacks(remote, TGTAEmptyPacks(), option)[@"failed"] boolValue],
			"the old parser did not count an answer of another type as a failure");
	TGTestExpectTrue(&outcome, [actual[@"failed"] boolValue],
			"the typed path counts a mismatched remote answer as a failed request");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestPacksDropEntriesWithoutAnId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *target = @{@"@type" : @"localizationTargetInfo", @"language_packs" : @[
		TGTAPackJSON(@"en", @{@"native_name" : @"English"}),
		TGTAPackJSON(nil, @{@"native_name" : @"Missing id, must be skipped"}),
		TGTAPackJSON(@"de", @{@"native_name" : @"Deutsch"}),
	]};
	TDError *error = nil;
	TDLocalizationTargetInfo *typed = TDDecodeAnswer(target, [TDLocalizationTargetInfo class], &error);
	NSArray *packs = TGFlattenTranslationPacks(typed);

	TGTestExpectEqualInteger(&outcome, packs.count, 2,
			"packs with no id must be dropped, leaving only the valid entries");
	TGTestExpectTrue(&outcome, [packs[0][@"id"] isEqualToString:@"en"],
			"the first valid pack must keep its original order");
	TGTestExpectTrue(&outcome, [packs[1][@"id"] isEqualToString:@"de"],
			"the second valid pack must keep its original order");

	return outcome;
}

TGTestOutcome TGTranslationAnswerTestPacksOfAnAbsentTargetAreEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	TDLocalizationTargetInfo *withoutField = TDDecodeAnswer(@{@"@type" : @"localizationTargetInfo"},
		[TDLocalizationTargetInfo class], &error);
	TGTestExpectEqualInteger(&outcome, TGFlattenTranslationPacks(withoutField).count, 0,
			"a target with no language_packs field flattens to an empty array");
	TGTestExpectEqualInteger(&outcome, TGFlattenTranslationPacks(nil).count, 0,
			"a nil target flattens to an empty array, not a crash");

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
