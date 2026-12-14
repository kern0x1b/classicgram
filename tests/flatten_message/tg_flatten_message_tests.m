#import "tg_flatten_message_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGFlattenContext.h"
#import "../../src/Wire/Flatten/TGServiceLine.h"
#import "../../src/Wire/Flatten/TGMessagePreview.h"
#import "../../src/Wire/Flatten/TGFlattenMessages.h"
#import "../../src/Wire/Message/TGMessageModel.h"
#import "../../src/Wire/Message/TGMessagePresentation.h"
#import "../../src/Model/TGReactionModels.h"
#import "../../src/Wire/Message/TGMessageMedia.h"
#import "../../src/Wire/Flatten/TGFlattenTranslationAnswer.h"
#import "../support/tg_flatten_message_fixture.h"
#import "TDLib.h"
#import "TDMessage.h"
#import "TDMessageContent.h"
#import <Foundation/Foundation.h>

static TDPollTypeQuiz *TGFlattenMessageTestQuizType(NSDictionary *flat) {
	TDPollType *type = TGMessagePoll(flat).type;
	return type.kind == TDPollTypeKindPollTypeQuiz ? (TDPollTypeQuiz *)type : nil;
}

static NSString *TGTestKindLabel(NSDictionary *content) {
	return TGMessageContentKindLabel([TDMessageContent objectWithJSON:content]);
}

static TGFlattenContext *TGFlattenMessageTestContext(void) {
	return TGFlattenMessageFixtureContext();
}

TGTestOutcome TGFlattenMessageTestFlattensTextMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000001,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000000,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{
				@"text" : @"hello world",
				@"entities" : @[
					TDFixtureJSON(@"textEntity", @{
						@"offset" : @0,
						@"length" : @5,
						@"type" : TDFixtureJSON(@"textEntityTypeBold", @{})}),
					TDFixtureJSON(@"textEntity", @{
						@"offset" : @6,
						@"length" : @5,
						@"type" : TDFixtureJSON(@"textEntityTypeDateTime", @{ @"unix_time" : @1700000000})}),
				],
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, flat != nil,
		"a well-formed raw TDLib text message must flatten to a dictionary, not nil");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"hello world"],
		"a plain text message's body must come from content.text.text");
	TGTestExpectTrue(&outcome, [TGMessageModel(flat).content.typeName isEqualToString:@"messageText"],
		"the raw TDLib content @type must be preserved verbatim as kind");
	TGTestExpectTrue(&outcome, [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()].isService == NO,
		"a plain text message must never be classified as a service message");
	TGTestExpectEqualInteger(&outcome, [TGMessageTextEntities(TGMessageModel(flat), TGFlattenMessageFixturePresentation(flat).text) count], 2,
		"both formatted text entities on the message body must survive flattening");
	TGTestExpectTrue(&outcome, ((TDTextEntity *)TGMessageTextEntities(TGMessageModel(flat), TGFlattenMessageFixturePresentation(flat).text)[0]).type.kind == TDTextEntityTypeKindTextEntityTypeBold,
		"textEntityTypeBold must stay a typed bold entity in the flat message");
	TGTestExpectTrue(&outcome, ((TDTextEntity *)TGMessageTextEntities(TGMessageModel(flat), TGFlattenMessageFixturePresentation(flat).text)[1]).type.kind == TDTextEntityTypeKindTextEntityTypeDateTime,
		"textEntityTypeDateTime must stay a typed date-time entity in the flat message");
	TGTestExpectEqualLongLong(&outcome,
		((TDTextEntityTypeDateTime *)((TDTextEntity *)TGMessageTextEntities(TGMessageModel(flat), TGFlattenMessageFixturePresentation(flat).text)[1]).type).unixTime, 1700000000,
		"a DateTime entity's unix_time must round-trip into its typed type");
	TGTestExpectEqualLongLong(&outcome, TGMessageModel(flat).identifier, 5000000001,
		"the message id must round-trip through flattening unchanged");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensPhotoWithCaption(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000002,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000001,
		@"content" : TDFixtureJSON(@"messagePhoto", @{
			@"photo" : TDFixtureJSON(@"photo", @{
				@"sizes" : @[
					TDFixtureJSON(@"photoSize", @{
						@"type" : @"m",
						@"photo" : TDFixtureJSON(@"file", @{ @"id" : @555}),
						@"width" : @800,
						@"height" : @600}),
				],
			}),
			@"caption" : TDFixtureJSON(@"formattedText", @{
				@"text" : @"look at this",
				@"entities" : @[],
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"look at this"],
		"a photo's caption must become the flattened text when present");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).caption isEqualToString:@"look at this"],
		"the caption must also be exposed separately under its own key");
	TGMessageMedia *media = [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)];
	TGTestExpectEqualLongLong(&outcome, media.thumbnailFileId.longLongValue, 555,
		"the largest photo size's file id must become the typed thumbnail file id");
	TGTestExpectEqualInteger(&outcome, media.width.integerValue, 800,
		"the largest photo size's width must be exposed as the typed width");
	TGTestExpectEqualInteger(&outcome, media.height.integerValue, 600,
		"the largest photo size's height must be exposed as the typed height");
	TGTestExpectTrue(&outcome, [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()].minithumbnail == nil,
		"a photo with no minithumbnail key must have no thumbnail, not crash or fabricate one");
	TGTestExpectTrue(&outcome, TGMessageModel(flat).isOutgoing == YES,
		"an outgoing photo message must flatten with outgoing set");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensVoiceNoteWaveform(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	const uint8_t waveformBytes[] = {0x01, 0x02, 0x03, 0x04, 0x05, 0x1F, 0x00, 0xFF};
	NSData *expectedWaveform = [NSData dataWithBytes:waveformBytes length:sizeof(waveformBytes)];

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000003,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000002,
		@"content" : TDFixtureJSON(@"messageVoiceNote", @{
			@"voice_note" : TDFixtureJSON(@"voiceNote", @{
				@"duration" : @12,
				@"waveform" : @"AQIDBAUfAP8=",
				@"voice" : TDFixtureJSON(@"file", @{
					@"id" : @777,
					@"size" : @34500,
					@"local" : TDFixtureJSON(@"localFile", @{
						@"path" : @"",
						@"is_downloading_active" : @NO,
						@"is_downloading_completed" : @NO,
						@"downloaded_size" : @0,
					}),
				}),
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGMessageMedia *media = [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)];
	TGTestExpectTrue(&outcome, [media.waveform isEqualToData:expectedWaveform],
		"the voice note's base64 waveform must decode to the exact original bytes");
	TGTestExpectEqualLongLong(&outcome, media.fileId.longLongValue, 777,
		"a voice note carries its audio file id as its typed file id, not photoId");
	TGTestExpectEqualInteger(&outcome, media.duration, 12,
		"the voice note's duration in seconds must round-trip");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@""],
		"a voice note with no caption must flatten to empty text, not a placeholder");
	TGTestExpectEqualLongLong(&outcome, media.fileSize, 34500,
		"the voice note file's size must come from its typed file");
	TGTestExpectTrue(&outcome, media.isDownloaded == NO,
		"a voice note file not yet downloaded must not be reported as local");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensVoiceNoteTranscript(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *withText = TDFixtureJSON(@"message", @{
		@"id" : @5000000101,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000010,
		@"content" : TDFixtureJSON(@"messageVoiceNote", @{
			@"voice_note" : TDFixtureJSON(@"voiceNote", @{
				@"duration" : @9,
				@"waveform" : @"",
				@"speech_recognition_result" : TDFixtureJSON(@"speechRecognitionResultText", @{
					@"text" : @"hello there",
				}),
				@"voice" : TDFixtureJSON(@"file", @{ @"id" : @888}),
			}),
		}),
	});

	NSDictionary *flatWithText = TGFlattenMessage(withText, TGFlattenMessageTestContext());

	TDSpeechRecognitionResult *textResult = TGTranscriptOfMessage(TGMessageModel(flatWithText));
	TGTestExpectTrue(&outcome, textResult.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultText,
		"a voice note with a finished speech_recognition_result must carry a text transcript");
	TGTestExpectTrue(&outcome, [TGTranscriptText(textResult) isEqualToString:@"hello there"],
		"a voice note's recognized text must survive flattening verbatim");

	NSDictionary *withoutResult = TDFixtureJSON(@"message", @{
		@"id" : @5000000102,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000011,
		@"content" : TDFixtureJSON(@"messageVoiceNote", @{
			@"voice_note" : TDFixtureJSON(@"voiceNote", @{
				@"duration" : @9,
				@"waveform" : @"",
				@"voice" : TDFixtureJSON(@"file", @{ @"id" : @889}),
			}),
		}),
	});

	NSDictionary *flatWithoutResult = TGFlattenMessage(withoutResult, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, TGTranscriptOfMessage(TGMessageModel(flatWithoutResult)) == nil,
		"a voice note with no speech_recognition_result must have no transcript, not crash or fabricate one");

	NSDictionary *videoNoteWithPending = TDFixtureJSON(@"message", @{
		@"id" : @5000000103,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000012,
		@"content" : TDFixtureJSON(@"messageVideoNote", @{
			@"video_note" : TDFixtureJSON(@"videoNote", @{
				@"duration" : @6,
				@"length" : @240,
				@"speech_recognition_result" : TDFixtureJSON(@"speechRecognitionResultPending", @{
					@"partial_text" : @"hello th",
				}),
				@"video" : TDFixtureJSON(@"file", @{ @"id" : @890}),
			}),
		}),
	});

	NSDictionary *flatVideoNote = TGFlattenMessage(videoNoteWithPending, TGFlattenMessageTestContext());

	TDSpeechRecognitionResult *pendingResult = TGTranscriptOfMessage(TGMessageModel(flatVideoNote));
	TGTestExpectTrue(&outcome, pendingResult.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultPending,
		"a video note mid-recognition must carry a pending transcript");
	TGTestExpectTrue(&outcome, [TGTranscriptText(pendingResult) isEqualToString:@"hello th"],
		"a pending video note transcript must carry its partial text");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensQuizPollWithCorrectOptionAndExplanation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000004,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000003,
		@"content" : TDFixtureJSON(@"messagePoll", @{
			@"poll" : TDFixtureJSON(@"poll", @{
				@"question" : TDFixtureJSON(@"formattedText", @{ @"text" : @"2+2=?"}),
				@"options" : @[
					TDFixtureJSON(@"pollOption", @{
						@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"3"}),
						@"voter_count" : @1,
						@"vote_percentage" : @25,
						@"is_chosen" : @NO}),
					TDFixtureJSON(@"pollOption", @{
						@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"4"}),
						@"voter_count" : @3,
						@"vote_percentage" : @75,
						@"is_chosen" : @YES}),
				],
				@"total_voter_count" : @4,
				@"is_anonymous" : @YES,
				@"can_get_voters" : @NO,
				@"is_closed" : @NO,
				@"type" : TDFixtureJSON(@"pollTypeQuiz", @{
					@"correct_option_ids" : @[ @1 ],
					@"explanation" : TDFixtureJSON(@"formattedText", @{
						@"text" : @"Basic math",
						@"entities" : @[
							TDFixtureJSON(@"textEntity", @{
								@"offset" : @0,
								@"length" : @5,
								@"type" : TDFixtureJSON(@"textEntityTypeBold", @{})}),
						],
					}),
				}),
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, TGMessagePoll(flat).type.kind == TDPollTypeKindPollTypeQuiz,
		"a poll with a pollTypeQuiz type must flatten as a quiz");
	TGTestExpectEqualLongLong(&outcome, [TGFlattenMessageTestQuizType(flat).correctOptionIds.firstObject longLongValue], 1,
		"the quiz's correct option index must round-trip from the poll type");
	TGTestExpectTrue(&outcome, [TGFlattenMessageTestQuizType(flat).explanation.text isEqualToString:@"Basic math"],
		"the quiz's explanation text must round-trip from the poll type");
	TGTestExpectEqualInteger(&outcome, [TGMessagePollExplanationEntities(flat) count], 1,
		"the quiz explanation's formatting entities must survive flattening");
	TGTestExpectTrue(&outcome, ((TDTextEntity *)TGMessagePollExplanationEntities(flat)[0]).type.kind == TDTextEntityTypeKindTextEntityTypeBold,
		"the quiz explanation's entity kind must stay typed like any other formatted text");
	TGTestExpectTrue(&outcome, [TGMessagePoll(flat).question.text isEqualToString:@"2+2=?"],
		"the poll question must round-trip from its formatted text");
	TGTestExpectEqualInteger(&outcome, TGMessagePoll(flat).options.count, 2,
		"both poll options must survive flattening");
	TGTestExpectEqualInteger(&outcome, TGMessagePoll(flat).totalVoterCount, 4,
		"the poll's total voter count must round-trip");
	TGTestExpectTrue(&outcome, TGMessagePoll(flat).canGetVoters == NO,
		"the poll's can_get_voters flag must round-trip from TDLib, not be re-derived");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text hasPrefix:@"2+2=?\n"],
		"the poll's rendered summary text must start with the question");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text rangeOfString:@"4 voted"].location != NSNotFound,
		"the poll's rendered summary text must end with the voter count line");

	return outcome;
}

static NSDictionary *TGFlattenMessageTestPollMessageWithAllowsRevoting(id allowsRevotingValue) {
	NSMutableDictionary *poll = [TDFixtureJSON(@"poll", @{
		@"question" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Sure?"}),
		@"options" : @[
			TDFixtureJSON(@"pollOption", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Yes"}),
				@"voter_count" : @1,
				@"vote_percentage" : @100,
				@"is_chosen" : @YES}),
			TDFixtureJSON(@"pollOption", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"No"}),
				@"voter_count" : @0,
				@"vote_percentage" : @0,
				@"is_chosen" : @NO}),
		],
		@"total_voter_count" : @1,
		@"is_anonymous" : @YES,
		@"can_get_voters" : @NO,
		@"is_closed" : @NO,
		@"type" : TDFixtureJSON(@"pollTypeRegular", @{}),
	}) mutableCopy];
	if (allowsRevotingValue)
		poll[@"allows_revoting"] = allowsRevotingValue;

	return TDFixtureJSON(@"message", @{
		@"id" : @5000000006,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000005,
		@"content" : TDFixtureJSON(@"messagePoll", @{
			@"poll" : [poll copy],
		}),
	});
}

TGTestOutcome TGFlattenMessageTestPollAllowsRevotingRoundTrips(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *revotable = TGFlattenMessageTestPollMessageWithAllowsRevoting(@YES);
	NSDictionary *revotableFlat = TGFlattenMessage(revotable, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, TGMessagePoll(revotableFlat).allowsRevoting == YES,
		"a poll with allows_revoting true must flatten with pollAllowsRevoting set");

	NSDictionary *locked = TGFlattenMessageTestPollMessageWithAllowsRevoting(@NO);
	NSDictionary *lockedFlat = TGFlattenMessage(locked, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, TGMessagePoll(lockedFlat).allowsRevoting == NO,
		"a poll with allows_revoting false must flatten with pollAllowsRevoting cleared");

	NSDictionary *missing = TGFlattenMessageTestPollMessageWithAllowsRevoting(nil);
	NSDictionary *missingFlat = TGFlattenMessage(missing, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, TGMessagePoll(missingFlat).allowsRevoting == NO,
		"a poll missing allows_revoting entirely must default pollAllowsRevoting to false");

	return outcome;
}

static NSNumber *TGFlattenMessageTestCorrectOptionId(id correctOptionIds) {
	NSMutableDictionary *type = [TDFixtureJSON(@"pollTypeQuiz", @{}) mutableCopy];
	if (correctOptionIds)
		type[@"correct_option_ids"] = correctOptionIds;
	TDPoll *poll = [TDPoll objectWithJSON:TDFixtureJSON(@"poll", @{ @"type" : type})];
	return ((TDPollTypeQuiz *)poll.type).correctOptionIds.firstObject;
}

TGTestOutcome TGFlattenMessageTestPollQuizCorrectOptionIdPicksFirstElement(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualLongLong(&outcome,
		[TGFlattenMessageTestCorrectOptionId(@[ @2, @0 ]) longLongValue], 2,
		"a quiz's correct option id must be the array's first element, not derived any other way");
	TGTestExpectTrue(&outcome, TGFlattenMessageTestCorrectOptionId(@[]) == nil,
		"an empty correct_option_ids array has no first element to carry");
	TGTestExpectTrue(&outcome, TGFlattenMessageTestCorrectOptionId(nil) == nil,
		"a missing correct_option_ids value has no first element to carry");
	TGTestExpectTrue(&outcome, TGFlattenMessageTestCorrectOptionId(@"not an array") == nil,
		"a malformed correct_option_ids value has no first element to carry, and must not crash");

	return outcome;
}

static NSDictionary *TGFlattenMessageTestPollMessageWithPercentages(NSArray<NSNumber *> *percentages,
	NSInteger totalVoterCount) {
	NSMutableArray *options = [NSMutableArray arrayWithCapacity:percentages.count];
	for (NSUInteger i = 0; i < percentages.count; i++) {
		[options addObject:TDFixtureJSON(@"pollOption", @{
			@"text" : TDFixtureJSON(@"formattedText", @{
				@"text" : [NSString stringWithFormat:@"Option %lu", (unsigned long)i]}),
			@"voter_count" : @0,
			@"vote_percentage" : percentages[i],
			@"is_chosen" : @NO,
		})];
	}
	return TDFixtureJSON(@"message", @{
		@"id" : @5000000005,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000004,
		@"content" : TDFixtureJSON(@"messagePoll", @{
			@"poll" : TDFixtureJSON(@"poll", @{
				@"question" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Which one?"}),
				@"options" : options,
				@"total_voter_count" : @(totalVoterCount),
				@"is_anonymous" : @YES,
				@"can_get_voters" : @NO,
				@"is_closed" : @NO,
			}),
		}),
	});
}

TGTestOutcome TGFlattenMessageTestPollOptionPercentagesSurviveFlatteningWithoutFloatTruncation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSArray<NSNumber *> *> *distributions = @[
		@[ @53, @47 ],
		@[ @33, @33, @34 ],
		@[ @34, @33, @33 ],
	];

	for (NSArray<NSNumber *> *percentages in distributions) {
		NSDictionary *message = TGFlattenMessageTestPollMessageWithPercentages(percentages, 3);
		NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());
		NSArray<TDPollOption *> *pollOptions = TGMessagePoll(flat).options;

		TGTestExpectEqualInteger(&outcome, pollOptions.count, percentages.count,
			"every option TDLib sent must survive flattening, none dropped or merged");

		NSInteger directSum = 0;
		for (NSUInteger i = 0; i < percentages.count; i++) {
			NSInteger votePercentage = pollOptions[i].votePercentage;
			TGTestExpectEqualInteger(&outcome, votePercentage, percentages[i].integerValue,
				"vote_percentage must round-trip through flattening exactly, untouched");

			directSum += votePercentage;
		}

		TGTestExpectEqualInteger(&outcome, directSum, 100,
			"reading vote_percentage directly (the fix) must always sum to exactly 100, "
			"matching TDLib's largest-remainder guarantee");
	}

	NSDictionary *message = TGFlattenMessageTestPollMessageWithPercentages(@[ @53, @47 ], 19);
	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());
	NSArray<TDPollOption *> *pollOptions = TGMessagePoll(flat).options;
	NSInteger floatRoundTripSum = 0;
	for (NSUInteger i = 0; i < pollOptions.count; i++) {
		NSInteger votePercentage = pollOptions[i].votePercentage;
		CGFloat fraction = votePercentage / 100.0f;
		floatRoundTripSum += (int)(fraction * 100);
	}
	TGTestExpectTrue(&outcome, floatRoundTripSum != 100,
		"this documents the bug the fix removes: re-deriving the percentage by dividing "
		"vote_percentage by 100.0f and truncating back loses precision (53 -> 52) so a "
		"53/47 split would have visibly summed to 99, not 100");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensDice(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000005,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000004,
		@"content" : TDFixtureJSON(@"messageDice", @{
			@"emoji" : @"\U0001F3B2",
			@"value" : @4,
			@"final_state" : TDFixtureJSON(@"diceStickersRegular", @{
				@"sticker" : TDFixtureJSON(@"sticker", @{
					@"format" : TDFixtureJSON(@"stickerFormatWebp", @{}),
					@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @999}),
					@"width" : @512,
					@"height" : @512,
					@"set_id" : @"123",
				}),
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessageModel(flat).content.typeName isEqualToString:@"messageDice"],
		"a dice message must keep messageDice as its flattened kind");
	TGMessageMedia *media = [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)];
	TGTestExpectEqualLongLong(&outcome, media.thumbnailFileId.longLongValue, 999,
		"a webp dice sticker's file id must become the typed thumbnail file id");
	TGTestExpectEqualLongLong(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)].stickerSetId, 123,
		"the dice sticker's set id must round-trip");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text rangeOfString:@"4"].location != NSNotFound,
		"the dice's rolled value must appear in the flattened text");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensVideoSticker(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000015,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000004,
		@"content" : TDFixtureJSON(@"messageSticker", @{
			@"sticker" : TDFixtureJSON(@"sticker", @{
				@"format" : TDFixtureJSON(@"stickerFormatWebm", @{}),
				@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @777}),
				@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @778})}),
				@"width" : @512,
				@"height" : @512,
				@"set_id" : @321,
				@"emoji" : @"\U0001F600",
			}),
		}),
	});

	TGMessageMedia *media = [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)];
	TGTestExpectTrue(&outcome, media.isAnimatedSticker,
		"a WebM sticker is marked as the playable webm kind, not left a still picture");
	TGTestExpectEqualLongLong(&outcome, media.fileId.longLongValue, 777,
		"the video file itself must be the document the chat downloads and plays");
	TGTestExpectEqualLongLong(&outcome, media.thumbnailFileId.longLongValue, 778,
		"the still thumbnail stays the picture shown until the video is ready");
	TGTestExpectEqualLongLong(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)].stickerSetId, 321,
		"the sticker's set id must round-trip");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensServiceActions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *joinMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000006,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000005,
		@"content" : TDFixtureJSON(@"messageChatAddMembers", @{
			@"member_user_ids" : @[ @1001 ],
		}),
	});

	NSDictionary *joinFlat = TGFlattenMessage(joinMessage, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessagePresentation presentationOfFlat:joinFlat context:TGFlattenMessageTestContext()].isService == YES,
		"a member-add service message must flatten with service set");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(joinFlat).text isEqualToString:@"Alice joined the group"],
		"a member joining who is also the sole added user must read as self-join, not an invite");
	TGTestExpectTrue(&outcome, [[TGMessagePresentation presentationOfFlat:joinFlat context:TGFlattenMessageTestContext()].serviceActor isEqualToString:@"Alice"],
		"the resolved actor name must be exposed as serviceActor for a service message");

	NSDictionary *photoMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000007,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000006,
		@"content" : TDFixtureJSON(@"messageChatChangePhoto", @{
			@"photo" : TDFixtureJSON(@"chatPhoto", @{
				@"sizes" : @[
					TDFixtureJSON(@"photoSize", @{
						@"type" : @"m",
						@"photo" : TDFixtureJSON(@"file", @{ @"id" : @333}),
						@"width" : @160,
						@"height" : @160}),
				],
			}),
		}),
	});

	NSDictionary *photoFlat = TGFlattenMessage(photoMessage, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessagePresentation presentationOfFlat:photoFlat context:TGFlattenMessageTestContext()].isService == YES,
		"a chat photo change must flatten as a service message");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(photoFlat).text isEqualToString:@"Alice changed group photo"],
		"a named actor changing a non-channel's photo must read as \"<actor> changed group photo\"");
	TGTestExpectEqualLongLong(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(photoMessage)].thumbnailFileId.longLongValue, 333,
		"the new chat photo's file id must carry through as the typed thumbnail file id");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestPinMessageDescriptorResolvesByContentKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *pinMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000010,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000009,
		@"content" : TDFixtureJSON(@"messagePinMessage", @{
			@"message_id" : @5000000000,
		}),
	});

	NSDictionary *pinFlat = TGFlattenMessage(pinMessage, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessageModel(pinFlat).content.typeName isEqualToString:@"messagePinMessage"],
			"a pin action must keep its raw content type as kind");
	TGTestExpectEqualLongLong(&outcome, [TGMessagePinnedTargetId(pinFlat) longLongValue], 5000000000,
		"a pin action must expose the pinned message's id so a downstream lookup can resolve it");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(pinFlat).text isEqualToString:@"Alice pinned a message"],
		"with no resolved target content at flatten time, the pin service line must fall back to the generic wording");

	NSString *photoDescriptor = TGPinnedDescriptorForContentKind(TDMessageContentKindMessagePhoto);
	TGTestExpectTrue(&outcome, [photoDescriptor isEqualToString:@"a photo"],
		"a resolved messagePhoto target must map to the photo pinned-descriptor string");

	NSString *videoNoteDescriptor = TGPinnedDescriptorForContentKind(TDMessageContentKindMessageVideoNote);
	TGTestExpectTrue(&outcome, [videoNoteDescriptor isEqualToString:@"a video message"],
		"a resolved messageVideoNote target must map to the video-message pinned-descriptor string");

	NSString *unknownDescriptor = TGPinnedDescriptorForContentKind(TDMessageContentKindMessageText);
	TGTestExpectTrue(&outcome, unknownDescriptor == nil,
		"plain text has no fixed descriptor noun, so the shared mapper must leave it to the caller");

	NSString *composedForPhoto = TGComposePinnedNotice(@"Alice", photoDescriptor);
	TGTestExpectTrue(&outcome, [composedForPhoto isEqualToString:@"Alice pinned a photo"],
		"composing an actor with a resolved descriptor must read as \"<actor> pinned <descriptor>\"");

	NSString *composedForNilDescriptor = TGComposePinnedNotice(@"Alice", nil);
	TGTestExpectTrue(&outcome, composedForNilDescriptor == nil,
		"composing with no descriptor must return nil so the caller can fall back to the generic wording");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensChatSetBackgroundOldMessageId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *revertibleMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000008,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000007,
		@"content" : TDFixtureJSON(@"messageChatSetBackground", @{
			@"old_background_message_id" : @5000000000,
			@"background" : TDFixtureJSON(@"chatBackground", @{
				@"background" : TDFixtureJSON(@"background", @{ @"id" : @"900"}),
			}),
			@"only_for_self" : @NO,
		}),
	});

	NSDictionary *revertibleFlat = TGFlattenMessage(revertibleMessage, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessageModel(revertibleFlat).content.typeName isEqualToString:@"messageChatSetBackground"],
			"a wallpaper change must keep its raw content type as kind");
	TGTestExpectEqualLongLong(&outcome, [TGMessageOldBackgroundId(revertibleFlat) longLongValue], 5000000000,
		"a wallpaper change that replaced an earlier one must expose that earlier message id so the chat can revert to it");
	TGTestExpectTrue(&outcome, !TGMessageBackgroundOnlyForSelf(revertibleFlat),
		"a background set for both sides must flatten only_for_self as false");
	TGTestExpectEqualLongLong(&outcome, [TGMessageBackgroundId(revertibleFlat) longLongValue], 900,
		"the new background's own id must flatten through so the chat can tell whether it is still the current one");

	NSDictionary *onlyForSelfMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000010,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000009,
		@"content" : TDFixtureJSON(@"messageChatSetBackground", @{
			@"old_background_message_id" : @5000000000,
			@"background" : TDFixtureJSON(@"chatBackground", @{
				@"background" : TDFixtureJSON(@"background", @{ @"id" : @"901"}),
			}),
			@"only_for_self" : @YES,
		}),
	});

	NSDictionary *onlyForSelfFlat = TGFlattenMessage(onlyForSelfMessage, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, TGMessageBackgroundOnlyForSelf(onlyForSelfFlat),
		"a background set only for self must flatten only_for_self as true so the revert action can be gated on it");

	NSDictionary *firstEverMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000009,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000008,
		@"content" : TDFixtureJSON(@"messageChatSetBackground", @{
			@"old_background_message_id" : @0,
			@"background" : TDFixtureJSON(@"chatBackground", @{}),
			@"only_for_self" : @NO,
		}),
	});

	NSDictionary *firstEverFlat = TGFlattenMessage(firstEverMessage, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, TGMessageOldBackgroundId(firstEverFlat) == nil,
		"a chat's first-ever wallpaper has nothing to revert to, so its old background message id must be nil");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestSecretChatAutoDeleteServiceMessageUsesSecretWording(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *autoDeleteContent = TDFixtureJSON(@"messageChatSetMessageAutoDeleteTime", @{
		@"message_auto_delete_time" : @60,
		@"from_user_id" : @1001,
	});

	NSDictionary *secretMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000100,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @4001,
		@"is_outgoing" : @NO,
		@"date" : @1700000100,
		@"content" : autoDeleteContent,
	});

	NSDictionary *secretFlat = TGFlattenMessage(secretMessage, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(secretFlat).text isEqualToString:@"Secret wording: self-destruct timer changed"],
		"a self-destruct-timer service message inside a secret chat must use the secret-specific wording");

	NSDictionary *groupMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000101,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000101,
		@"content" : autoDeleteContent,
	});

	NSDictionary *groupFlat = TGFlattenMessage(groupMessage, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(groupFlat).text isEqualToString:@"Alice set messages to automatically delete after 1 minute"],
		"the same content in a non-secret chat must keep the existing generic auto-delete wording");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestDestructDeadlineTracksWallClockAcrossReopens(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSTimeInterval openedAt = 1000.0;
	NSTimeInterval deadline = TGDestructDeadlineFromRemaining(10.0, openedAt);
	TGTestExpectTrue(&outcome, deadline == openedAt + 10.0,
		"a freshly-opened message's deadline must be now plus the reported remaining seconds");

	NSTimeInterval remainingRightAway = TGRemainingSecondsUntilDestruct(deadline, openedAt);
	TGTestExpectTrue(&outcome, remainingRightAway == 10.0,
		"reading remaining time at the moment of opening must return the full duration");

	NSTimeInterval remainingAfterSixSeconds = TGRemainingSecondsUntilDestruct(deadline, openedAt + 6.0);
	TGTestExpectTrue(&outcome, remainingAfterSixSeconds == 4.0,
		"reopening a still-live message later must return the decayed remaining time, not the original duration");

	NSTimeInterval remainingAfterExpiry = TGRemainingSecondsUntilDestruct(deadline, openedAt + 30.0);
	TGTestExpectTrue(&outcome, remainingAfterExpiry == 0.0,
		"reading remaining time past the deadline must clamp to zero, never go negative");

	NSTimeInterval deadlineForUnstarted = TGDestructDeadlineFromRemaining(0.0, openedAt);
	TGTestExpectTrue(&outcome, deadlineForUnstarted == 0.0,
		"a message whose self-destruct timer has not started yet must produce no deadline");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensReactionChips(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000008,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000007,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"nice", @"entities" : @[]}),
		}),
		@"interaction_info" : TDFixtureJSON(@"messageInteractionInfo", @{
			@"view_count" : @0,
			@"reactions" : TDFixtureJSON(@"messageReactions", @{
				@"reactions" : @[
					TDFixtureJSON(@"messageReaction", @{
						@"type" : TDFixtureJSON(@"reactionTypeEmoji", @{ @"emoji" : @"\U0001F44D"}),
						@"total_count" : @3,
						@"is_chosen" : @YES}),
					TDFixtureJSON(@"messageReaction", @{
						@"type" : TDFixtureJSON(@"reactionTypeEmoji", @{ @"emoji" : @"\U00002764"}),
						@"total_count" : @1,
						@"is_chosen" : @NO}),
				],
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGMessagePresentation *reacted = [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()];
	TGTestExpectEqualInteger(&outcome, reacted.reactionChips.count, 2,
		"both reactions on the message must survive presentation into reactionChips");
	TGReactionChip *thumb = reacted.reactionChips[0];
	TGTestExpectTrue(&outcome,
		[thumb.emoji isEqualToString:@"\U0001F44D"],
		"the first reaction chip's emoji must round-trip unchanged");
	TGTestExpectTrue(&outcome, thumb.chosen == YES,
		"a reaction the account itself picked must round-trip as chosen");
	TGTestExpectTrue(&outcome,
		[reacted.reactions isEqualToString:@"\U0001F44D 3  \U00002764 1"],
		"the reactions summary string must be built from the same chips, in order");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensForwardedMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000009,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000008,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"look at this", @"entities" : @[]}),
		}),
		@"forward_info" : TDFixtureJSON(@"messageForwardInfo", @{
			@"origin" : TDFixtureJSON(@"messageOriginChannel", @{
				@"chat_id" : @3001,
				@"message_id" : @42,
				@"author_signature" : @"News",
			}),
			@"date" : @1699999999,
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGMessagePresentation *forwarded = [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()];

	TGTestExpectTrue(&outcome, [forwarded.forwardFrom isEqualToString:@"News"],
		"a channel forward with an author signature must use that signature as the forward label");
	TGTestExpectEqualLongLong(&outcome, forwarded.forwardChatId, 3001,
		"the forward origin's channel chat id must round-trip");
	TGTestExpectEqualLongLong(&outcome, forwarded.forwardMessageId, 42,
			"the forward origin's source message id must round-trip");
	TGTestExpectTrue(&outcome, [TGMessageModel(flat).forwardInfo.origin isKindOfClass:TDMessageOriginChannel.class] == YES,
		"a messageOriginChannel forward must have a channel origin");

	NSDictionary *userForwardMessage = TDFixtureJSON(@"message", @{
		@"id" : @5000000010,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000009,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hi", @"entities" : @[]}),
		}),
		@"forward_info" : TDFixtureJSON(@"messageForwardInfo", @{
			@"origin" : TDFixtureJSON(@"messageOriginUser", @{ @"sender_user_id" : @1002}),
			@"date" : @1699999998,
		}),
	});

	NSDictionary *userForwardFlat =
		TGFlattenMessage(userForwardMessage, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [[TGMessagePresentation presentationOfFlat:userForwardFlat context:TGFlattenMessageTestContext()].forwardFrom isEqualToString:@"Bob"],
			"a messageOriginUser forward must resolve the sender's name through the injected resolver");
	TGTestExpectTrue(&outcome, [TGMessageModel(userForwardFlat).forwardInfo.origin isKindOfClass:TDMessageOriginChannel.class] == NO,
		"a user forward must not have a channel origin");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensReplyThatQuotesAnotherMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000011,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000010,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"agreed", @"entities" : @[]}),
		}),
		@"reply_to" : TDFixtureJSON(@"messageReplyToMessage", @{
			@"chat_id" : @2001,
			@"message_id" : @4000000123,
			@"origin" : TDFixtureJSON(@"messageOriginUser", @{ @"sender_user_id" : @1002}),
			@"quote" : TDFixtureJSON(@"textQuote", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"quoted snippet", @"entities" : @[]}),
				@"is_manual" : @NO,
			}),
			@"content" : TDFixtureJSON(@"messageText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"quoted snippet"}),
			}),
		}),
	});

	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(message, TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];

	TGTestExpectEqualLongLong(&outcome, [presented.replyId longLongValue], 4000000123,
		"the replied-to message id must round-trip from reply_to.message_id");
	TGTestExpectEqualLongLong(&outcome, presented.replyChatId, 2001,
		"a same-chat reply must carry reply_to.chat_id even when it equals the message's own chat");
	TGTestExpectTrue(&outcome, [presented.replyText isEqualToString:@"quoted snippet"],
		"the quoted text must come from the reply's quote, not the reply's fallback content");
	TGTestExpectTrue(&outcome, [presented.replyAuthor isEqualToString:@"Bob"],
		"the reply's origin user must be resolved through the injected name resolver");
	TGTestExpectTrue(&outcome, presented.replyIsFragment == NO,
		"a quote that is not manually selected must not be flagged as a fragment");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensReplyFromDiscussionGroupToLinkedChannel(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000013,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2002,
		@"is_outgoing" : @NO,
		@"date" : @1700000012,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"first!", @"entities" : @[]}),
		}),
		@"reply_to" : TDFixtureJSON(@"messageReplyToMessage", @{
			@"chat_id" : @3001,
			@"message_id" : @4000000456,
			@"origin" : TDFixtureJSON(@"messageOriginChannel", @{ @"chat_id" : @3001, @"message_id" : @4000000456}),
			@"quote" : [NSNull null],
			@"content" : TDFixtureJSON(@"messageText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"channel post"}),
			}),
		}),
	});

	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(message, TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];

	TGTestExpectEqualLongLong(&outcome, presented.replyChatId, 3001,
		"a discussion-group comment's reply must carry the linked channel's chat id, "
		"not the comment's own chat");
	TGTestExpectTrue(&outcome, presented.replyChatId != [message[@"chat_id"] longLongValue],
		"the reply's chat id must legitimately differ from the message's own chat when "
		"the reply crosses from a discussion group to its linked channel");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensReplyToStory(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000012,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @3001,
		@"is_outgoing" : @NO,
		@"date" : @1700000011,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"nice story", @"entities" : @[]}),
		}),
		@"reply_to" : TDFixtureJSON(@"messageReplyToStory", @{
			@"story_poster_chat_id" : @3001,
			@"story_id" : @42,
		}),
	});

	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(message, TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];

	TGTestExpectEqualLongLong(&outcome, [presented.replyId longLongValue], 42,
		"a story reply must carry the story id so the reply header renders at all");
	TGTestExpectEqualLongLong(&outcome, presented.replyChatId, 0,
		"a story reply has no messageReplyToMessage.chat_id and must fall back to 0/unknown");
	TGTestExpectTrue(&outcome, presented.replyText.length > 0,
		"a story reply must carry non-empty reply text so no bogus message lookup is triggered");
	TGTestExpectTrue(&outcome, presented.replyKindLabel.length > 0,
		"a story reply must carry a reply-to-story label");
	TGTestExpectTrue(&outcome, [presented.replyAuthor isEqualToString:@"News Channel"],
		"a story reply must resolve the poster's chat title for the reply author");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensExpiredMediaMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000012,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000011,
		@"content" : TDFixtureJSON(@"messageExpiredVideo", @{
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessageModel(flat).content.typeName isEqualToString:@"messageExpiredVideo"],
		"an expired video message must keep messageExpiredVideo as its flattened kind");
	TGTestExpectTrue(&outcome, [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()].isService == NO,
		"an expired video is a real bubble message, not a system service line");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"Video has expired"],
		"an expired video must flatten to the fixed \"Video has expired\" placeholder text");
	TGTestExpectTrue(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)].thumbnailFileId == nil,
		"an expired video carries no retrievable photo file id");
	TGTestExpectTrue(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)].fileId == nil,
		"an expired video carries no retrievable document file id");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensExpiredPhotoMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000013,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000012,
		@"content" : TDFixtureJSON(@"messageExpiredPhoto", @{
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessageModel(flat).content.typeName isEqualToString:@"messageExpiredPhoto"],
		"an expired photo message must keep messageExpiredPhoto as its flattened kind");
	TGTestExpectTrue(&outcome, [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()].isService == NO,
		"an expired photo is a real bubble message, not a system service line");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"Photo has expired"],
		"an expired photo must flatten to the fixed \"Photo has expired\" placeholder text");
	TGTestExpectTrue(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)].thumbnailFileId == nil,
		"an expired photo carries no retrievable photo file id");
	TGTestExpectTrue(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)].fileId == nil,
		"an expired photo carries no retrievable document file id");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensChannelPostComments(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *withComments = TDFixtureJSON(@"message", @{
		@"id" : @5000000020,
		@"sender_id" : TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @3001}),
		@"chat_id" : @3001,
		@"is_outgoing" : @NO,
		@"is_channel_post" : @YES,
		@"date" : @1700000020,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"news", @"entities" : @[]}),
		}),
		@"interaction_info" : TDFixtureJSON(@"messageInteractionInfo", @{
			@"view_count" : @1200,
			@"reply_info" : TDFixtureJSON(@"messageReplyInfo", @{
				@"reply_count" : @7,
				@"last_message_id" : @5000000099,
				@"recent_replier_ids" : @[
					TDFixtureJSON(@"messageSenderUser", @{
						@"user_id" : @1001}),
					TDFixtureJSON(@"messageSenderChat", @{
						@"chat_id" : @3002}),
					TDFixtureJSON(@"messageSenderUser", @{
						@"user_id" : @1002}),
				],
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(withComments, TGFlattenMessageTestContext());

	TGTestExpectEqualLongLong(&outcome, TGMessageModel(flat).interactionInfo.replyInfo.replyCount, 7,
		"a channel post's reply_count must round-trip into the typed reply count");
	TGTestExpectTrue(&outcome, TGMessageModel(flat).interactionInfo.replyInfo != nil,
		"a channel post carrying reply_info has a linked discussion thread");
	TGTestExpectEqualLongLong(&outcome, TGMessageModel(flat).interactionInfo.replyInfo.lastMessageId, 5000000099,
		"the discussion thread's last_message_id must round-trip into commentLastMessageId");
	NSArray *repliers = [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()].commentReplierIds;
	TGTestExpectEqualLongLong(&outcome, (long long)repliers.count, 2,
		"only messageSenderUser entries count as repliers; an anonymous messageSenderChat replier is dropped");
	TGTestExpectEqualLongLong(&outcome, [repliers[0] longLongValue], 1001,
		"the first user replier id must round-trip in order");

	NSDictionary *withoutDiscussion = TDFixtureJSON(@"message", @{
		@"id" : @5000000021,
		@"sender_id" : TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @3001}),
		@"chat_id" : @3001,
		@"is_outgoing" : @NO,
		@"is_channel_post" : @YES,
		@"date" : @1700000021,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"no comments here", @"entities" : @[]}),
		}),
	});

	NSDictionary *bareFlat = TGFlattenMessage(withoutDiscussion, TGFlattenMessageTestContext());
	TGTestExpectEqualLongLong(&outcome, TGMessageModel(bareFlat).interactionInfo.replyInfo.replyCount, 0,
		"a channel post with no reply_info at all must flatten to zero comments, not crash");
	TGTestExpectTrue(&outcome, TGMessageModel(bareFlat).interactionInfo.replyInfo == nil,
		"a channel post with no linked discussion group carries no comment thread");

	NSDictionary *freshDiscussion = TDFixtureJSON(@"message", @{
		@"id" : @5000000022,
		@"sender_id" : TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @3001}),
		@"chat_id" : @3001,
		@"is_outgoing" : @NO,
		@"is_channel_post" : @YES,
		@"date" : @1700000022,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"first post", @"entities" : @[]}),
		}),
		@"interaction_info" : TDFixtureJSON(@"messageInteractionInfo", @{
			@"view_count" : @10,
			@"reply_info" : TDFixtureJSON(@"messageReplyInfo", @{
				@"reply_count" : @0,
				@"last_message_id" : @0,
				@"recent_replier_ids" : @[],
			}),
		}),
	});

	NSDictionary *freshFlat = TGFlattenMessage(freshDiscussion, TGFlattenMessageTestContext());
	TGTestExpectEqualLongLong(&outcome, TGMessageModel(freshFlat).interactionInfo.replyInfo.replyCount, 0,
		"a linked discussion group with no comments yet still flattens to zero, not a missing field");
	TGTestExpectTrue(&outcome, TGMessageModel(freshFlat).interactionInfo.replyInfo != nil,
		"a channel post with a linked discussion group has a thread even before the first comment arrives");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensMessageEffectId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *withEffect = TDFixtureJSON(@"message", @{
		@"id" : @5000000030,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000030,
		@"effect_id" : @"1234567890123",
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"party time", @"entities" : @[]}),
		}),
	});
	NSDictionary *flat = TGFlattenMessage(withEffect, TGFlattenMessageTestContext());
	TGTestExpectEqualLongLong(&outcome, [TGMessagePresentation presentationOfFlat:flat context:TGFlattenMessageTestContext()].effectId, 1234567890123LL,
		"a message's effect_id must round-trip into effectId");

	NSDictionary *withoutEffect = TDFixtureJSON(@"message", @{
		@"id" : @5000000031,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000031,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"ordinary message", @"entities" : @[]}),
		}),
	});
	NSDictionary *bareFlat = TGFlattenMessage(withoutEffect, TGFlattenMessageTestContext());
	TGTestExpectEqualLongLong(&outcome, [TGMessagePresentation presentationOfFlat:bareFlat context:TGFlattenMessageTestContext()].effectId, 0,
		"a message with no effect_id at all must flatten to zero, not crash");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensSlotMachineDice(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000040,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000040,
		@"content" : TDFixtureJSON(@"messageDice", @{
			@"emoji" : @"🎰",
			@"value" : @64,
			@"final_state" : TDFixtureJSON(@"diceStickersSlotMachine", @{
				@"background" : TDFixtureJSON(@"sticker", @{
					@"format" : TDFixtureJSON(@"stickerFormatWebp", @{}),
					@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @901}),
					@"width" : @512,
					@"height" : @512,
					@"set_id" : @"123",
				}),
				@"lever" : TDFixtureJSON(@"sticker", @{
					@"format" : TDFixtureJSON(@"stickerFormatWebp", @{}),
					@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @902}),
					@"width" : @512,
					@"height" : @512,
					@"set_id" : @"123",
				}),
				@"left_reel" : TDFixtureJSON(@"sticker", @{
					@"format" : TDFixtureJSON(@"stickerFormatWebp", @{}),
					@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @903}),
					@"width" : @512,
					@"height" : @512,
					@"set_id" : @"123",
				}),
				@"center_reel" : TDFixtureJSON(@"sticker", @{
					@"format" : TDFixtureJSON(@"stickerFormatWebp", @{}),
					@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @904}),
					@"width" : @512,
					@"height" : @512,
					@"set_id" : @"123",
				}),
				@"right_reel" : TDFixtureJSON(@"sticker", @{
					@"format" : TDFixtureJSON(@"stickerFormatWebp", @{}),
					@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @905}),
					@"width" : @512,
					@"height" : @512,
					@"set_id" : @"123",
				}),
			}),
		}),
	});

	NSDictionary *flat = TGFlattenMessage(message, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGMessageModel(flat).content.typeName isEqualToString:@"messageDice"],
		"a slot-machine dice must still flatten to the messageDice kind");
	TGTestExpectEqualLongLong(&outcome, [TGMessageMedia mediaOf:TGFlattenMessageFixtureMessage(message)].thumbnailFileId.longLongValue, 904,
		"a slot-machine result must show its center_reel sticker, not the background or an empty slot");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensSenderIdentity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *fromUser = TDFixtureJSON(@"message", @{
		@"id" : @5000000041,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000041,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"from a user", @"entities" : @[]}),
		}),
	});

	NSDictionary *userFlat = TGFlattenMessage(fromUser, TGFlattenMessageTestContext());
	TGTestExpectEqualLongLong(&outcome, TGMessageSenderUserId(userFlat), 1001,
		"a messageSenderUser must flatten its user_id into senderId");
	TGTestExpectEqualLongLong(&outcome, TGMessageSenderChatId(userFlat), 0,
		"a messageSenderUser must flatten to a zero senderChatId, not the missing chat_id");

	NSDictionary *fromChat = TDFixtureJSON(@"message", @{
		@"id" : @5000000042,
		@"sender_id" : TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @3003}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000042,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"sent as a channel identity", @"entities" : @[]}),
		}),
	});

	NSDictionary *chatFlat = TGFlattenMessage(fromChat, TGFlattenMessageTestContext());
	TGTestExpectEqualLongLong(&outcome, TGMessageSenderUserId(chatFlat), 0,
		"a messageSenderChat must not collapse into a fake user id of the chat_id");
	TGTestExpectEqualLongLong(&outcome, TGMessageSenderChatId(chatFlat), 3003,
		"a messageSenderChat must flatten its chat_id into senderChatId so the identity is not lost");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensSchedulingState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *scheduled = TDFixtureJSON(@"message", @{
		@"id" : @5000000043,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000043,
		@"scheduling_state" : TDFixtureJSON(@"messageSchedulingStateSendAtDate", @{ @"send_date" : @1800000000}),
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"send me later", @"entities" : @[]}),
		}),
	});

	TGTestExpectTrue(&outcome, TGFlattenMessageFixtureMessage(scheduled).schedulingState != nil,
		"a raw message with a populated scheduling_state must be recognised as scheduled");
	NSDictionary *scheduledFlat = TGFlattenMessage(scheduled, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, TGMessageModel(scheduledFlat).schedulingState != nil,
		"a scheduled message's flattened form must carry its scheduling state");

	NSDictionary *ordinary = TDFixtureJSON(@"message", @{
		@"id" : @5000000044,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000044,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"send me now", @"entities" : @[]}),
		}),
	});

	TGTestExpectTrue(&outcome, TGFlattenMessageFixtureMessage(ordinary).schedulingState == nil,
		"a raw message with no scheduling_state must not be recognised as scheduled");
	NSDictionary *ordinaryFlat = TGFlattenMessage(ordinary, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, TGMessageModel(ordinaryFlat).schedulingState == nil,
		"an ordinary message's flattened form carries no scheduling state");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFlattensCaptionAboveMediaAndLinkPreviewOptions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *photoAboveMedia = TDFixtureJSON(@"message", @{
		@"id" : @5000000045,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000045,
		@"content" : TDFixtureJSON(@"messagePhoto", @{
			@"photo" : TDFixtureJSON(@"photo", @{
				@"sizes" : @[
					TDFixtureJSON(@"photoSize", @{
						@"type" : @"m",
						@"photo" : TDFixtureJSON(@"file", @{ @"id" : @556}),
						@"width" : @800,
						@"height" : @600}),
				],
			}),
			@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"above the photo", @"entities" : @[]}),
			@"show_caption_above_media" : @YES,
		}),
	});

	NSDictionary *aboveFlat = TGFlattenMessage(photoAboveMedia, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, TGFlattenMessageFixturePresentation(aboveFlat).captionAboveMedia,
		"a photo whose caption was placed above the media must flatten captionAboveMedia true, "
		"so an unrelated edit can preserve it instead of silently moving the caption below");

	NSDictionary *photoBelowMedia = TDFixtureJSON(@"message", @{
		@"id" : @5000000046,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000046,
		@"content" : TDFixtureJSON(@"messagePhoto", @{
			@"photo" : TDFixtureJSON(@"photo", @{
				@"sizes" : @[
					TDFixtureJSON(@"photoSize", @{
						@"type" : @"m",
						@"photo" : TDFixtureJSON(@"file", @{ @"id" : @557}),
						@"width" : @800,
						@"height" : @600}),
				],
			}),
			@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"below the photo", @"entities" : @[]}),
		}),
	});

	NSDictionary *belowFlat = TGFlattenMessage(photoBelowMedia, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, !TGFlattenMessageFixturePresentation(belowFlat).captionAboveMedia,
		"a photo with no show_caption_above_media key must flatten captionAboveMedia false, not crash or default true");

	NSDictionary *textWithCustomPreview = TDFixtureJSON(@"message", @{
		@"id" : @5000000047,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000047,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"check example.com", @"entities" : @[]}),
			@"link_preview_options" : TDFixtureJSON(@"linkPreviewOptions", @{
				@"is_disabled" : @YES,
				@"url" : @"",
				@"force_small_media" : @NO,
				@"force_large_media" : @NO,
				@"show_above_text" : @NO,
			}),
		}),
	});

	NSDictionary *previewFlat = TGFlattenMessage(textWithCustomPreview, TGFlattenMessageTestContext());
	TGMessagePresentation *previewPresented = [TGMessagePresentation presentationOfFlat:previewFlat context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome, [previewPresented.linkPreviewOptions isKindOfClass:NSDictionary.class],
		"a text message's link_preview_options must flatten to a dictionary the edit path can replay unchanged");
	TGTestExpectTrue(&outcome, [previewPresented.linkPreviewOptions[@"is_disabled"] boolValue],
		"a text message whose preview was explicitly disabled must flatten that state so an unrelated edit can preserve it");

	NSDictionary *textWithoutPreviewOptions = TDFixtureJSON(@"message", @{
		@"id" : @5000000048,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000048,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"no preview key at all", @"entities" : @[]}),
		}),
	});

	NSDictionary *noPreviewFlat = TGFlattenMessage(textWithoutPreviewOptions, TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, [TGMessagePresentation presentationOfFlat:noPreviewFlat context:TGFlattenMessageTestContext()].linkPreviewOptions == nil,
		"a text message with no link_preview_options key must present no link preview options, not crash or fabricate one");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestPresentationDeadlinesUseContextNow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGFlattenContext *context = [TGFlattenContext new];
	context.now = 1000.0;
	TDMessage *timed = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{
		@"id" : @5000000060,
		@"is_outgoing" : @NO,
		@"date" : @1700000060,
		@"self_destruct_in" : @300.0,
		@"content" : TDFixtureJSON(@"messageLiveLocation", @{
			@"location" : TDFixtureJSON(@"liveLocation", @{ @"live_period" : @900}),
			@"expires_in" : @400,
		}),
	})];
	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:@{TGMessageModelKey : timed} context:context];
	TGTestExpectTrue(&outcome, presented.destructAt == 1300.0,
		"a self-destruct deadline must be the context's now plus self_destruct_in, not the wall clock");
	TGTestExpectTrue(&outcome, presented.liveExpiresAt == 1400.0,
		"a live location's deadline must be the context's now plus expires_in, not the wall clock");
	TGTestExpectEqualLongLong(&outcome, presented.livePeriod, 900,
		"a live location's live_period must come from the typed location");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestChecklistPresentationNamesCompleters(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *checklist = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{
		@"id" : @5000000070,
		@"is_outgoing" : @NO,
		@"date" : @1700000070,
		@"content" : TDFixtureJSON(@"messageChecklist", @{
			@"list" : TDFixtureJSON(@"checklist", @{
				@"title" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Plan", @"entities" : @[]}),
				@"tasks" : @[
					TDFixtureJSON(@"checklistTask", @{ @"id" : @1,
						@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"book", @"entities" : @[]}),
						@"completed_by" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1002}),
						@"completion_date" : @1700000071}),
					TDFixtureJSON(@"checklistTask", @{ @"id" : @2,
						@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"pack", @"entities" : @[]})}),
				],
				@"can_add_tasks" : @YES,
				@"can_mark_tasks_as_done" : @YES,
				@"others_can_add_tasks" : @NO,
				@"others_can_mark_tasks_as_done" : @YES,
			}),
		}),
	})];
	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:@{TGMessageModelKey : checklist} context:TGFlattenMessageTestContext()];
	NSArray *tasks = presented.checklistTasks;
	TGTestExpectEqualLongLong(&outcome, tasks.count, 2,
		"a checklist's tasks must present one row per task, in order");
	TGTestExpectTrue(&outcome, [tasks[0][@"done"] boolValue] && [tasks[0][@"completedByName"] isEqualToString:@"Bob"],
		"a completed task must name the user who completed it, looked up through the context");
	TGTestExpectTrue(&outcome, ![tasks[1][@"done"] boolValue] && [tasks[1][@"completedByName"] length] == 0,
		"an open task must present no completer name");
	TGTestExpectTrue(&outcome, [presented.checklistTitle isEqualToString:@"Plan"] && presented.checklistCanAdd &&
		presented.checklistCanMark && !presented.checklistOthersCanAdd && presented.checklistOthersCanMark,
		"the checklist's title and its four permission flags must come from the typed list");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestFailedSendPresentationReadsRetryFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *failed = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{
		@"id" : @5000000081,
		@"is_outgoing" : @YES,
		@"date" : @1700000081,
		@"sending_state" : TDFixtureJSON(@"messageSendingStateFailed", @{
			@"error" : TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"PAID"}),
			@"can_retry" : @YES,
			@"need_another_sender" : @NO,
			@"need_another_reply_quote" : @YES,
			@"need_drop_reply" : @YES,
			@"required_paid_message_star_count" : @142,
			@"retry_after" : @0.0,
		}),
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"paid", @"entities" : @[]}),
		}),
	})];
	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:@{TGMessageModelKey : failed} context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome, presented.canRetry && presented.needAnotherReplyQuote && presented.needDropReply,
		"a failed send must present its retry and reply-quote flags from the typed sending state");
	TGTestExpectEqualLongLong(&outcome, presented.requiredPaidMessageStarCount, 142,
		"a failed send must present the paid star count it still requires");
	TGTestExpectTrue(&outcome, presented.sendErrorMessage.length > 0,
		"a failed send must present a non-empty error message");

	TDMessage *sent = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{
		@"id" : @5000000082,
		@"is_outgoing" : @YES,
		@"date" : @1700000082,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"sent", @"entities" : @[]}),
		}),
	})];
	TGMessagePresentation *sentPresented = [TGMessagePresentation presentationOfFlat:@{TGMessageModelKey : sent} context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome,
		!sentPresented.canRetry && !sentPresented.needAnotherReplyQuote && !sentPresented.needDropReply &&
			sentPresented.requiredPaidMessageStarCount == 0 && sentPresented.sendErrorMessage.length == 0,
		"a message without a failed sending state must present no retry, no reply change and no error");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestRichPresentationReadsBlocks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *rich = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{
		@"id" : @5000000080,
		@"is_outgoing" : @NO,
		@"date" : @1700000080,
		@"content" : TDFixtureJSON(@"messageRichMessage", @{
			@"message" : TDFixtureJSON(@"richMessage", @{
				@"blocks" : @[
					TDFixtureJSON(@"pageBlockKicker", @{ @"kicker" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Digest"})}),
					TDFixtureJSON(@"pageBlockTitle", @{ @"title" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Morning"})}),
					TDFixtureJSON(@"pageBlockSubtitle", @{ @"subtitle" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Sub"})}),
					TDFixtureJSON(@"pageBlockParagraph", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"One"})}),
					TDFixtureJSON(@"pageBlockPhoto", @{
						@"photo" : TDFixtureJSON(@"photo", @{ @"sizes" : @[
							TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @112}), @"width" : @400, @"height" : @300}),
							TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @555}), @"width" : @800, @"height" : @600}),
						]}),
						@"caption" : TDFixtureJSON(@"pageBlockCaption", @{
							@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @""}),
							@"credit" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @""}),
						}),
						@"url" : @"",
						@"has_spoiler" : @NO,
					}),
					TDFixtureJSON(@"pageBlockParagraph", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Two"})}),
				],
				@"is_rtl" : @NO,
				@"is_full" : @NO,
			}),
		}),
	})];
	TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:@{TGMessageModelKey : rich} context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome, [presented.richKicker isEqualToString:@"Digest"] && [presented.richTitle isEqualToString:@"Morning"] &&
		[presented.richSubtitle isEqualToString:@"Sub"],
		"a rich message's kicker, title and subtitle must come from its page blocks");
	TGTestExpectTrue(&outcome, [presented.richSnippet isEqualToString:@"One  Two"],
		"a rich message's snippet must join its paragraphs with two spaces");
	TGTestExpectEqualLongLong(&outcome, presented.richCoverFileId.longLongValue, 555,
		"a rich message's cover must be the file of its largest photo size");
	TGTestExpectTrue(&outcome, presented.richCoverW.integerValue == 800 && presented.richCoverH.integerValue == 600,
		"a rich message's cover must report the size of its largest photo size");
	TGTestExpectTrue(&outcome, !presented.richMessageIsFull && !presented.richMessageIsRtl && presented.richMessageBlocks.count == 6,
		"a rich message that is not full must keep its flags and all of its blocks");
	TGTestExpectTrue(&outcome, [TGRichMessageTitle(rich.content) isEqualToString:@"Morning"],
		"the title the chat list and the quote read must be the title the presentation reads");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestSendErrorMessageReadsSlowModeFromChatsById(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *failedSending = TDFixtureJSON(@"messageSendingStateFailed", @{
		@"error" : TDFixtureJSON(@"error", @{ @"code" : @429, @"message" : @"Too Many Requests: retry after 300"}),
		@"retry_after" : @300.0,
	});

	NSDictionary *messageInSlowModeChat = TDFixtureJSON(@"message", @{
		@"id" : @5000000049,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000049,
		@"sending_state" : failedSending,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"rate limited", @"entities" : @[]}),
		}),
	});

	TGFlattenContext *slowModeContext = TGFlattenMessageTestContext();
	slowModeContext.slowModeDelayByChatId = @{@2001 : @300};

	TGMessagePresentation *inSlowModeChat = [TGMessagePresentation presentationOfFlat:@{TGMessageModelKey : TGFlattenMessageFixtureMessage(messageInSlowModeChat)} context:slowModeContext];
	TGMessagePresentation *withoutSlowMode = [TGMessagePresentation presentationOfFlat:@{TGMessageModelKey : TGFlattenMessageFixtureMessage(messageInSlowModeChat)} context:TGFlattenMessageTestContext()];

	TGTestExpectTrue(&outcome,
		inSlowModeChat.sendErrorMessage.length > 0,
		"a failed send in a chat with a known slow mode delay must surface a non-empty error message");
	TGTestExpectTrue(&outcome,
		![inSlowModeChat.sendErrorMessage isEqualToString:withoutSlowMode.sendErrorMessage],
		"the same failed-send error must read differently once the context reports slow mode active for the chat");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestCallCarriesItsTitleAndDurationApart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *answered = TDFixtureJSON(@"message", @{
		@"id" : @9101,
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000060,
		@"content" : TDFixtureJSON(@"messageCall", @{
			@"is_video" : @NO,
			@"duration" : @5412,
			@"discard_reason" : TDFixtureJSON(@"callDiscardReasonHungUp", @{}),
		}),
	});
	NSDictionary *flatAnswered = TGFlattenMessage(answered, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome,
		[[TGMessagePresentation presentationOfFlat:flatAnswered context:TGFlattenMessageTestContext()].callTitle isEqualToString:@"Outgoing Call"],
		"a call carries its title on its own, so the chat bubble never has to parse it back "
		"out of a sentence that another language writes differently");
	TGTestExpectEqualLongLong(&outcome, [TGMessagePresentation presentationOfFlat:flatAnswered context:TGFlattenMessageTestContext()].callDuration, 5412,
		"and its length in seconds, rather than as words inside brackets");
	TGTestExpectTrue(&outcome,
		[flatAnswered[@"extra"] rangeOfString:@"Outgoing Call"].location != NSNotFound,
		"the one-line form the chat list shows still reads as before");

	NSDictionary *missed = TDFixtureJSON(@"message", @{
		@"id" : @9102,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000061,
		@"content" : TDFixtureJSON(@"messageCall", @{
			@"is_video" : @YES,
			@"duration" : @0,
			@"discard_reason" : TDFixtureJSON(@"callDiscardReasonMissed", @{}),
		}),
	});
	NSDictionary *flatMissed = TGFlattenMessage(missed, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome,
		[[TGMessagePresentation presentationOfFlat:flatMissed context:TGFlattenMessageTestContext()].callTitle isEqualToString:@"Missed Video Call"],
		"a missed video call names itself as one");
	TGTestExpectEqualLongLong(&outcome, [TGMessagePresentation presentationOfFlat:flatMissed context:TGFlattenMessageTestContext()].callDuration, 0,
		"a missed call has no length to show");

	NSDictionary *missedWithDuration = TDFixtureJSON(@"message", @{
		@"id" : @9103,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000062,
		@"content" : TDFixtureJSON(@"messageCall", @{
			@"is_video" : @NO,
			@"duration" : @17,
			@"discard_reason" : TDFixtureJSON(@"callDiscardReasonMissed", @{}),
		}),
	});
	NSDictionary *flatMissedWithDuration =
		TGFlattenMessage(missedWithDuration, TGFlattenMessageTestContext());

	TGTestExpectEqualLongLong(&outcome,
		[TGMessagePresentation presentationOfFlat:flatMissedWithDuration context:TGFlattenMessageTestContext()].callDuration, 0,
		"a missed call that the server still gave a duration shows none, the way the "
		"one-line form has always behaved");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestDisappearingMediaSaysSoInTheChatList(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *ordinaryPhoto = @{
		@"id" : @9201,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000070,
		@"content" : TDFixtureJSON(@"messagePhoto", @{}),
	};
	TGTestExpectTrue(&outcome,
		[TGMessagePreview(TGFlattenMessageFixtureMessage(ordinaryPhoto), TGFlattenMessageTestContext())
			isEqualToString:@"Photo"],
		"an ordinary photo reads as a photo in the chat list");

	NSDictionary *secretPhoto = @{
		@"id" : @9202,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000071,
		@"content" : TDFixtureJSON(@"messagePhoto", @{ @"is_secret" : @YES}),
	};
	TGTestExpectTrue(&outcome,
		[TGMessagePreview(TGFlattenMessageFixtureMessage(secretPhoto), TGFlattenMessageTestContext())
			isEqualToString:@"Disappearing Photo"],
		"a photo that disappears says so, the way the notification for it already did");

	NSDictionary *viewOnceVideo = @{
		@"id" : @9203,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000072,
		@"self_destruct_type" : TDFixtureJSON(@"messageSelfDestructTypeImmediately", @{}),
		@"content" : TDFixtureJSON(@"messageVideo", @{}),
	};
	TGTestExpectTrue(&outcome,
		[TGMessagePreview(TGFlattenMessageFixtureMessage(viewOnceVideo), TGFlattenMessageTestContext())
			isEqualToString:@"Disappearing Video"],
		"a view-once video does too, whether the server marks it secret or self-destructing");

	NSDictionary *captionedSecretPhoto = @{
		@"id" : @9204,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000073,
		@"content" : TDFixtureJSON(@"messagePhoto", @{ @"is_secret" : @YES, @"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"look at this"})}),
	};
	TGTestExpectTrue(&outcome,
		[TGMessagePreview(TGFlattenMessageFixtureMessage(captionedSecretPhoto), TGFlattenMessageTestContext())
			isEqualToString:@"Disappearing Photo"],
		"and its caption stays inside the chat rather than being repeated in the list, "
		"where a passer-by would read what the sender meant to show once");

	NSDictionary *captionedPhoto = @{
		@"id" : @9205,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000074,
		@"content" : TDFixtureJSON(@"messagePhoto", @{ @"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"look at this"})}),
	};
	TGTestExpectTrue(&outcome,
		[TGMessagePreview(TGFlattenMessageFixtureMessage(captionedPhoto), TGFlattenMessageTestContext())
			isEqualToString:@"look at this"],
		"an ordinary photo still previews by its caption");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestADisappearingCaptionNeverLeavesTheChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *viewOncePhoto = TDFixtureJSON(@"message", @{
		@"id" : @9301,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000080,
		@"self_destruct_type" : TDFixtureJSON(@"messageSelfDestructTypeImmediately", @{}),
		@"content" : TDFixtureJSON(@"messagePhoto", @{
			@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"the words meant to be seen once"})}),
	});
	NSDictionary *flat = TGFlattenMessage(viewOncePhoto, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"Disappearing Photo"],
		"the row's own text names the kind, where the caption used to stand in for it and "
		"was then repeated by the reply bar, the pinned banner and every search result");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).captionText isEqualToString:@""],
		"and the caption is not carried alongside it either");

	NSDictionary *ordinaryPhoto = TDFixtureJSON(@"message", @{
		@"id" : @9302,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000081,
		@"content" : TDFixtureJSON(@"messagePhoto", @{
			@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"an ordinary caption"})}),
	});
	NSDictionary *ordinary = TGFlattenMessage(ordinaryPhoto, TGFlattenMessageTestContext());

	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(ordinary).text isEqualToString:@"an ordinary caption"],
		"an ordinary photo still carries its caption as its text");
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(ordinary).captionText isEqualToString:@"an ordinary caption"],
		"and alongside it");

	NSDictionary *replyToSecret = TDFixtureJSON(@"message", @{
		@"id" : @9303,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000082,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{@"text" : @"answering", @"entities" : @[]})}),
		@"reply_to" : TDFixtureJSON(@"messageReplyToMessage", @{
			@"message_id" : @9301,
			@"chat_id" : @2001,
			@"content" : TDFixtureJSON(@"messagePhoto", @{ @"is_secret" : @YES, @"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"the words meant to be seen once"})})}),
	});
	TGMessagePresentation *reply = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(replyToSecret, TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];

	TGTestExpectTrue(&outcome,
		[reply.replyKindLabel isEqualToString:@"Disappearing Photo"],
		"a reply to a disappearing photo names it as one in the quote bar");
	TGTestExpectTrue(&outcome,
		[reply.replyText rangeOfString:@"meant to be seen once"].location == NSNotFound,
		"and does not quote the caption the sender meant to be seen once");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestAReplyNamesEveryKindItCanQuote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary * (^replyTo)(NSDictionary *) = ^NSDictionary *(NSDictionary *repliedContent) {
		return TDFixtureJSON(@"message", @{
			@"id" : @9401,
			@"chat_id" : @2001,
			@"is_outgoing" : @NO,
			@"date" : @1700000090,
			@"content" : TDFixtureJSON(@"messageText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{@"text" : @"answering", @"entities" : @[]})}),
			@"reply_to" : TDFixtureJSON(@"messageReplyToMessage", @{
				@"message_id" : @9400,
				@"chat_id" : @2001,
				@"content" : repliedContent}),
		});
	};

	TGMessagePresentation *venue = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(replyTo(TDFixtureJSON(@"messageVenue", @{})),
		TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome, [venue.replyKindLabel isEqualToString:@"Location"],
		"a reply to a venue names it, where the quote line used to sit on an ellipsis that "
		"never resolved because the original had no text of its own");

	TGMessagePresentation *checklist = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(replyTo(TDFixtureJSON(@"messageChecklist", @{})),
		TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome, [checklist.replyKindLabel isEqualToString:@"Checklist"],
		"a reply to a checklist names it");

	TGMessagePresentation *call = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(replyTo(TDFixtureJSON(@"messageCall", @{
		@"is_video" : @NO,
		@"discard_reason" : TDFixtureJSON(@"callDiscardReasonHungUp", @{})})),
		TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome, [call.replyKindLabel isEqualToString:@"Incoming Call"],
		"a reply to a call names the call, in the same words the bubble uses");

	TGMessagePresentation *missedVideoCall = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(replyTo(TDFixtureJSON(@"messageCall", @{
		@"is_video" : @YES,
		@"discard_reason" : TDFixtureJSON(@"callDiscardReasonMissed", @{})})),
		TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome,
		[missedVideoCall.replyKindLabel isEqualToString:@"Missed Video Call"],
		"and a missed video call the same way");

	TGMessagePresentation *groupCall = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(replyTo(TDFixtureJSON(@"messageGroupCall", @{
		@"was_missed" : @NO})),
		TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()];
	TGTestExpectTrue(&outcome,
		[groupCall.replyKindLabel isEqualToString:@"Incoming Group Call"],
		"a group call too");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestPaidAndUnsupportedKindsAreNamedEverywhere(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *paid = @{
		@"id" : @9501,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000100,
		@"content" : TDFixtureJSON(@"messagePaidMedia", @{ @"star_count" : @50}),
	};
	TGTestExpectTrue(&outcome,
		[TGMessagePreview(TGFlattenMessageFixtureMessage(paid), TGFlattenMessageTestContext())
			isEqualToString:@"Paid media"],
		"a paid post names itself in the chat list rather than falling through to the "
		"unsupported line");

	NSDictionary *unsupported = @{
		@"id" : @9502,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000101,
		@"content" : TDFixtureJSON(@"messageUnsupported", @{}),
	};
	TGTestExpectTrue(&outcome,
		[TGMessagePreview(TGFlattenMessageFixtureMessage(unsupported), TGFlattenMessageTestContext())
			rangeOfString:@"not supported"]
				.location != NSNotFound,
		"a kind this build cannot draw says so in the chat list");

	NSDictionary *replyToPaid = TDFixtureJSON(@"message", @{
		@"id" : @9503,
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000102,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{@"text" : @"answering", @"entities" : @[]})}),
		@"reply_to" : TDFixtureJSON(@"messageReplyToMessage", @{
			@"message_id" : @9501,
			@"chat_id" : @2001,
			@"content" : TDFixtureJSON(@"messagePaidMedia", @{ @"star_count" : @50})}),
	});
	TGTestExpectTrue(&outcome,
		[[TGMessagePresentation presentationOfFlat:TGFlattenMessage(replyToPaid, TGFlattenMessageTestContext()) context:TGFlattenMessageTestContext()].replyKindLabel
			isEqualToString:@"Paid media"],
		"and the quote bar names it too, where it used to hold an ellipsis for a message "
		"that had already arrived");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestTheSharedKindTableNamesWhatEachSurfaceNeeds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGTestKindLabel(TDFixtureJSON(@"messageChecklist", @{}))
			isEqualToString:@"Checklist"],
		"the table every surface now falls through to names a checklist");
	TGTestExpectTrue(&outcome,
		[TGTestKindLabel(TDFixtureJSON(@"messageExpiredVideoNote", @{}))
			isEqualToString:@"Expired video message"],
		"and an expired round note");
	TGTestExpectTrue(&outcome,
		[TGTestKindLabel(TDFixtureJSON(@"messagePhoto", @{
			@"is_secret" : @YES}))
			isEqualToString:@"Disappearing Photo"],
		"and names a disappearing photo before anything reaches for its caption");
	TGTestExpectTrue(&outcome,
		TGTestKindLabel(@{@"@type" : @"messageSomethingTelegramAddedLater"}) == nil,
		"a kind it has never heard of returns nothing, which is each caller's cue to use "
		"its own wording");
	TGTestExpectTrue(&outcome, TGTestKindLabel(nil) == nil,
		"and so does no content at all");

	return outcome;
}

static NSString *TGFlattenMessageTestPreview(NSDictionary *content) {
	return TGMessagePreview([TDMessage objectWithJSON:TDFixtureJSON(@"message", @{ @"content" : content})], TGFlattenMessageTestContext());
}

TGTestOutcome TGFlattenMessageTestPreviewReadsTypedKindTitles(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *document = TGFlattenMessageTestPreview(TDFixtureJSON(@"messageDocument", @{
		@"document" : TDFixtureJSON(@"document", @{ @"file_name" : @"Report.pdf"}),
	}));
	TGTestExpectTrue(&outcome, [document isEqualToString:@"Report.pdf"],
		"a document message must preview as its file name");
	NSString *unnamedDocument = TGFlattenMessageTestPreview(TDFixtureJSON(@"messageDocument", @{
		@"document" : TDFixtureJSON(@"document", @{ @"file_name" : @""}),
	}));
	TGTestExpectTrue(&outcome, [unnamedDocument isEqualToString:@"File"],
		"a document without a file name must preview as the generic file label");

	NSString *audio = TGFlattenMessageTestPreview(TDFixtureJSON(@"messageAudio", @{
		@"audio" : TDFixtureJSON(@"audio", @{ @"title" : @"Blue in Green"}),
	}));
	TGTestExpectTrue(&outcome, [audio isEqualToString:@"Blue in Green"],
		"an audio message must preview as its title");

	NSString *poll = TGFlattenMessageTestPreview(TDFixtureJSON(@"messagePoll", @{
		@"poll" : TDFixtureJSON(@"poll", @{ @"question" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Lunch?"})}),
	}));
	TGTestExpectTrue(&outcome, [poll isEqualToString:@"Lunch?"],
		"a poll must preview as its question text");

	NSString *game = TGFlattenMessageTestPreview(TDFixtureJSON(@"messageGame", @{
		@"game" : TDFixtureJSON(@"game", @{ @"title" : @"Snake"}),
	}));
	TGTestExpectTrue(&outcome, [game isEqualToString:@"Snake"],
		"a game message must preview as its title");

	NSString *invoice = TGFlattenMessageTestPreview(TDFixtureJSON(@"messageInvoice", @{
		@"product_info" : TDFixtureJSON(@"productInfo", @{ @"title" : @"Premium Pack"}),
	}));
	TGTestExpectTrue(&outcome, [invoice isEqualToString:@"Premium Pack"],
		"an invoice must preview as its product title");

	NSString *checklist = TGFlattenMessageTestPreview(TDFixtureJSON(@"messageChecklist", @{
		@"list" : TDFixtureJSON(@"checklist", @{ @"title" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Groceries"})}),
	}));
	TGTestExpectTrue(&outcome, [checklist isEqualToString:@"Groceries"],
		"a checklist must preview as its title text");

	NSString *dice = TGFlattenMessageTestPreview(TDFixtureJSON(@"messageDice", @{ @"emoji" : @"🎲"}));
	TGTestExpectTrue(&outcome, [dice isEqualToString:@"🎲"],
		"a dice message must preview as its emoji");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestKindLabelReadsTypedKindTitles(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *poll = TGTestKindLabel(TDFixtureJSON(@"messagePoll", @{
		@"poll" : TDFixtureJSON(@"poll", @{ @"question" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Lunch?"})}),
	}));
	TGTestExpectTrue(&outcome, [poll isEqualToString:@"Lunch?"],
		"a poll's kind label must be its question text");
	NSString *unnamedPoll = TGTestKindLabel(TDFixtureJSON(@"messagePoll", @{}));
	TGTestExpectTrue(&outcome, [unnamedPoll isEqualToString:@"Poll"],
		"a poll without a question must fall back to the generic poll label");

	NSString *invoice = TGTestKindLabel(TDFixtureJSON(@"messageInvoice", @{
		@"product_info" : TDFixtureJSON(@"productInfo", @{ @"title" : @"Premium Pack"}),
	}));
	TGTestExpectTrue(&outcome, [invoice isEqualToString:@"Premium Pack"],
		"an invoice's kind label must be its product title");
	NSString *unnamedInvoice = TGTestKindLabel(TDFixtureJSON(@"messageInvoice", @{}));
	TGTestExpectTrue(&outcome, [unnamedInvoice isEqualToString:@"Invoice"],
		"an invoice without a product title must fall back to the generic invoice label");

	NSString *sticker = TGTestKindLabel(TDFixtureJSON(@"messageSticker", @{
		@"sticker" : TDFixtureJSON(@"sticker", @{ @"emoji" : @"🙂"}),
	}));
	TGTestExpectTrue(&outcome, [sticker isEqualToString:@"Sticker 🙂"],
		"a sticker's kind label must name its emoji");
	NSString *unnamedSticker = TGTestKindLabel(TDFixtureJSON(@"messageSticker", @{}));
	TGTestExpectTrue(&outcome, [unnamedSticker isEqualToString:@"Sticker"],
		"a sticker without an emoji must fall back to the generic sticker label");

	NSString *animatedEmoji = TGTestKindLabel(TDFixtureJSON(@"messageAnimatedEmoji", @{ @"emoji" : @"👍"}));
	TGTestExpectTrue(&outcome, [animatedEmoji isEqualToString:@"Sticker 👍"],
		"an animated emoji's kind label must name its emoji the way a sticker's does");

	return outcome;
}

TGTestOutcome TGFlattenMessageTestGiftsReadTDLibIntegerShapes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *stars = TDFixtureJSON(@"message", @{
		@"id" : @5000000003,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"content" : TDFixtureJSON(@"messageGiftedStars", @{ @"gifter_user_id" : @"1001", @"receiver_user_id" : @"1002", @"star_count" : @"150"}),
	});
	NSString *starsLine = TGMessagePreview(TGFlattenMessageFixtureMessage(stars), TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, [starsLine containsString:@"150"],
		"an int64 star count sent as a JSON string, which is how TDLib writes it, reads as its "
		"number");

	NSDictionary *premium = TDFixtureJSON(@"message", @{
		@"id" : @5000000004,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"content" : TDFixtureJSON(@"messageGiftedPremium", @{ @"gifter_user_id" : @"1001", @"receiver_user_id" : @"1002", @"month_count" : @3, @"day_count" : @0}),
	});
	NSString *premiumLine = TGMessagePreview(TGFlattenMessageFixtureMessage(premium), TGFlattenMessageTestContext());
	TGTestExpectTrue(&outcome, [premiumLine containsString:@"3"],
		"an int32 month count sent as a JSON number reads as its number");

	return outcome;
}
