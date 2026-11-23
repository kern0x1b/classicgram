#import "tg_flatten_search_tests.h"
#import "TDFixtures.h"
#import "../../src/TDLibClient/TGSearchDerivation.h"
#import "TDMessageContent.h"
#import <Foundation/Foundation.h>

static NSString *TGSearchTextOfJSON(NSDictionary *content) {
	return TGSearchTextForContent([TDMessageContent objectWithJSON:content]);
}

static NSNumber *TGSearchPhotoIdOfJSON(NSDictionary *content) {
	return TGSearchPhotoIdForContent([TDMessageContent objectWithJSON:content]);
}

TGTestOutcome TGFlattenSearchTestTextForContentPrefersMessageText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messageText", @{
		@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello world"}),
	});

	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(content) isEqualToString:@"hello world"],
		"a content dict carrying a formattedText 'text' must return that text verbatim, regardless of its @type");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestTextForContentPrefersNonEmptyCaption(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messagePhoto", @{
		@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"a caption"}),
	});

	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(content) isEqualToString:@"a caption"],
		"a non-empty caption must take priority over the type-specific fallback text");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestTextForContentIgnoresEmptyCaption(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messagePhoto", @{
		@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @""}),
	});

	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(content) isEqualToString:@"Photo"],
		"an empty caption must not suppress the type-specific fallback text");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestTextForContentCoversMediaKindsWithoutCaption(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messagePhoto", @{})) isEqualToString:@"Photo"],
		"messagePhoto with no text or caption must fall back to 'Photo'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageVideo", @{})) isEqualToString:@"Video"],
		"messageVideo with no text or caption must fall back to 'Video'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageVideoNote", @{})) isEqualToString:@"Video Message"],
		"messageVideoNote with no text or caption must fall back to 'Video Message'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageVoiceNote", @{})) isEqualToString:@"Voice message"],
		"messageVoiceNote with no text or caption must fall back to 'Voice message'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageAnimation", @{})) isEqualToString:@"GIF"],
		"messageAnimation with no text or caption must fall back to 'GIF'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageSticker", @{})) isEqualToString:@"Sticker"],
		"messageSticker with no text or caption must fall back to 'Sticker'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageLocation", @{})) isEqualToString:@"Location"],
		"messageLocation with no text or caption must fall back to 'Location'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageLiveLocation", @{})) isEqualToString:@"Live location"],
		"messageLiveLocation with no text or caption must fall back to 'Live location'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageContact", @{})) isEqualToString:@"Contact"],
		"messageContact with no text or caption must fall back to 'Contact'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messagePoll", @{})) isEqualToString:@"Poll"],
		"messagePoll with no text or caption must fall back to 'Poll'");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageCall", @{})) isEqualToString:@"Call"],
		"messageCall with no text or caption must fall back to 'Call'");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestTextForContentDocumentUsesFileNameOrFallback(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *named = TDFixtureJSON(@"messageDocument", @{
		@"document" : TDFixtureJSON(@"document", @{ @"file_name" : @"report.pdf"}),
	});
	NSDictionary *unnamed = TDFixtureJSON(@"messageDocument", @{
		@"document" : TDFixtureJSON(@"document", @{ @"file_name" : @""}),
	});

	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(named) isEqualToString:@"report.pdf"],
		"messageDocument with a non-empty file_name must return that file name");
	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(unnamed) isEqualToString:@"File"],
		"messageDocument with an empty file_name must fall back to 'File'");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestTextForContentAudioUsesTitleOrFallback(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *titled = TDFixtureJSON(@"messageAudio", @{
		@"audio" : TDFixtureJSON(@"audio", @{ @"title" : @"Song Name"}),
	});
	NSDictionary *untitled = TDFixtureJSON(@"messageAudio", @{
		@"audio" : TDFixtureJSON(@"audio", @{ @"title" : @""}),
	});

	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(titled) isEqualToString:@"Song Name"],
		"messageAudio with a non-empty title must return that title");
	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(untitled) isEqualToString:@"Audio"],
		"messageAudio with an empty title must fall back to 'Audio'");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestTextForContentFallsBackForUnknownKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = @{@"@type" : @"messageSomethingTelegramAddedLater"};

	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(content) isEqualToString:@""],
		"a content @type this build has never heard of flattens to an empty string rather "
		"than crashing or inventing a name for it");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageUnsupported", @{}))
			rangeOfString:@"not supported"]
				.location != NSNotFound,
		"a message TDLib itself calls unsupported says so in the row, where the search "
		"result used to be a blank line");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestTextForContentFallsBackForNonDictionaryInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGSearchTextOfJSON(nil) isEqualToString:@""],
			"a nil content must flatten to an empty string, not crash");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON((NSDictionary *)@"not a dictionary") isEqualToString:@""],
		"a non-dictionary content must flatten to an empty string, not crash");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestPhotoIdForContentMessagePhotoReturnsLargestSize(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messagePhoto", @{
		@"photo" : TDFixtureJSON(@"photo", @{
			@"sizes" : @[
				TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @101})}),
				TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @202})}),
			],
		}),
	});

	NSNumber *photoId = TGSearchPhotoIdOfJSON(content);

	TGTestExpectTrue(&outcome, photoId != nil,
			"messagePhoto with non-empty sizes must resolve a photo id, not nil");
	TGTestExpectEqualLongLong(&outcome, [photoId longLongValue], 202,
			"messagePhoto must pick the last (largest) size's photo id, not the first");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestPhotoIdForContentMessagePhotoReturnsNilWhenNoSizes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messagePhoto", @{
		@"photo" : @{@"sizes" : @[]},
	});

	TGTestExpectTrue(&outcome, TGSearchPhotoIdOfJSON(content) == nil,
			"messagePhoto with an empty sizes array must resolve to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestPhotoIdForContentThumbnailKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *video = TDFixtureJSON(@"messageVideo", @{
		@"video" : TDFixtureJSON(@"video", @{ @"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @11})})}),
	});
	NSDictionary *videoNote = TDFixtureJSON(@"messageVideoNote", @{
		@"video_note" : TDFixtureJSON(@"videoNote", @{ @"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @12})})}),
	});
	NSDictionary *animation = TDFixtureJSON(@"messageAnimation", @{
		@"animation" : TDFixtureJSON(@"animation", @{ @"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @13})})}),
	});
	NSDictionary *document = TDFixtureJSON(@"messageDocument", @{
		@"document" : TDFixtureJSON(@"document", @{ @"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @14})})}),
	});
	NSDictionary *sticker = TDFixtureJSON(@"messageSticker", @{
		@"sticker" : TDFixtureJSON(@"sticker", @{ @"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @15})})}),
	});

	TGTestExpectEqualLongLong(&outcome, [TGSearchPhotoIdOfJSON(video) longLongValue], 11,
		"messageVideo must resolve its photo id from video.thumbnail.file.id");
	TGTestExpectEqualLongLong(&outcome, [TGSearchPhotoIdOfJSON(videoNote) longLongValue], 12,
		"messageVideoNote must resolve its photo id from video_note.thumbnail.file.id");
	TGTestExpectEqualLongLong(&outcome, [TGSearchPhotoIdOfJSON(animation) longLongValue], 13,
		"messageAnimation must resolve its photo id from animation.thumbnail.file.id");
	TGTestExpectEqualLongLong(&outcome, [TGSearchPhotoIdOfJSON(document) longLongValue], 14,
		"messageDocument must resolve its photo id from document.thumbnail.file.id");
	TGTestExpectEqualLongLong(&outcome, [TGSearchPhotoIdOfJSON(sticker) longLongValue], 15,
			"messageSticker must resolve its photo id from sticker.thumbnail.file.id");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestPhotoIdForContentReturnsNilWhenThumbnailMissing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *noThumbnail = TDFixtureJSON(@"messageVideo", @{
		@"video" : @{@"duration" : @5},
	});
	NSDictionary *noMedia = TDFixtureJSON(@"messageVideo", @{
	});

	TGTestExpectTrue(&outcome, TGSearchPhotoIdOfJSON(noThumbnail) == nil,
		"a video with no thumbnail dict must resolve to nil, not crash");
	TGTestExpectTrue(&outcome, TGSearchPhotoIdOfJSON(noMedia) == nil,
			"a video content with no video dict at all must resolve to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestPhotoIdForContentReturnsNilForKindWithoutPhotoKey(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messageVoiceNote", @{
		@"voice_note" : @{@"thumbnail" : @{@"file" : @{@"id" : @99}}},
	});

	TGTestExpectTrue(&outcome, TGSearchPhotoIdOfJSON(content) == nil,
			"messageVoiceNote has no photo-bearing key in the dispatcher, so it must resolve to nil even with a thumbnail present");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestPhotoIdForContentReturnsNilForNonDictionaryInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGSearchPhotoIdOfJSON(nil) == nil,
		"a nil content must resolve to nil, not crash");
	TGTestExpectTrue(&outcome, TGSearchPhotoIdOfJSON((NSDictionary *)@42) == nil,
			"a non-dictionary content must resolve to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenSearchTestRowsNameTheKindsTheyCannotQuote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageChecklist", @{}))
			isEqualToString:@"Checklist"],
		"a checklist names itself in a search row, where the row used to be blank");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messagePaidMedia", @{}))
			isEqualToString:@"Paid media"],
		"and so does a paid post");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageExpiredPhoto", @{}))
			isEqualToString:@"Photo has expired"],
		"and an expired photo");
	TGTestExpectTrue(&outcome,
		[TGSearchTextOfJSON(TDFixtureJSON(@"messageGroupCall", @{
			@"was_missed" : @NO}))
			isEqualToString:@"Incoming Group Call"],
		"and a group call, in the words the chat uses for it");

	NSDictionary *secretPhoto = TDFixtureJSON(@"messagePhoto", @{
		@"is_secret" : @YES,
		@"caption" : @{@"text" : @"the words meant to be seen once"}});
	TGTestExpectTrue(&outcome,
			[TGSearchTextOfJSON(secretPhoto) isEqualToString:@"Disappearing Photo"],
			"a disappearing photo names itself in search too, rather than handing its caption "
			"to a list of results anyone can scroll");

	return outcome;
}
