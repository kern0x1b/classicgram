#import "tg_flatten_account_tests.h"
#import "../../src/TDLibClient/TGAccountDerivation.h"
#import "TDAuthenticationCodeType.h"
#import "TDAudios.h"
#import "TDReceivedGifts.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleForTelegramMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *type = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeTelegramMessage"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(type, @"+1234567890")
					isEqualToString:@"We've sent the code to the Telegram app for +1234567890 on your other device."],
			"authenticationCodeTypeTelegramMessage must describe the code as sent to another Telegram app");
	TGTestExpectTrue(&outcome,
			[TGAccountNextTitle(type) isEqualToString:@"Send code via Telegram"],
			"authenticationCodeTypeTelegramMessage's next-step title must offer to send via Telegram");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleForSms(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *sms = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeSms"}];
	TDAuthenticationCodeType *smsWord = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeSmsWord"}];
	TDAuthenticationCodeType *smsPhrase = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeSmsPhrase"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(sms, @"+1234567890")
					isEqualToString:@"We've sent an SMS with an activation code to your phone +1234567890."],
			"authenticationCodeTypeSms must describe the code as an SMS to the given phone number");
	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(sms, @"")
					isEqualToString:@"We've sent an SMS with an activation code to your phone your phone."],
			"authenticationCodeTypeSms with no phone number must fall back to \"your phone\"");
	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(smsWord, @"+1234567890")
					isEqualToString:@"We've sent an SMS with an activation code to your phone +1234567890."],
			"authenticationCodeTypeSmsWord must describe the code the same as a plain SMS");
	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(smsPhrase, @"+1234567890")
					isEqualToString:@"We've sent an SMS with an activation code to your phone +1234567890."],
			"authenticationCodeTypeSmsPhrase must describe the code the same as a plain SMS");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(sms) isEqualToString:@"Send the code as an SMS"],
			"authenticationCodeTypeSms's next-step title must offer to send via SMS");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(smsWord) isEqualToString:@"Send the code as an SMS"],
			"authenticationCodeTypeSmsWord's next-step title must offer to send via SMS");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(smsPhrase) isEqualToString:@"Send the code as an SMS"],
			"authenticationCodeTypeSmsPhrase's next-step title must offer to send via SMS");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleForCall(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *type = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeCall"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(type, @"+1234567890")
					isEqualToString:@"We are calling your phone to dictate a code."],
			"authenticationCodeTypeCall must describe the code as dictated over a call");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(type) isEqualToString:@"Call me to dictate the code"],
			"authenticationCodeTypeCall's next-step title must offer to call again");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleForMissedCall(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *type = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeMissedCall"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(type, @"+1234567890")
					isEqualToString:@"Please enter the last digits\nof the number that called."],
			"authenticationCodeTypeMissedCall must warn not to answer and explain the last-digits trick");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(type) isEqualToString:@"Call me to dictate the code"],
			"authenticationCodeTypeMissedCall's next-step title must offer to call again");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleForFlashCall(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *type = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeFlashCall"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(type, @"+1234567890")
					isEqualToString:@"We are calling your phone. Do not answer."],
			"authenticationCodeTypeFlashCall must warn not to answer, without the last-digits explanation");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(type) isEqualToString:@"Call me to dictate the code"],
			"authenticationCodeTypeFlashCall's next-step title must offer to call again");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleForFragment(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *type = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeFragment"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(type, @"+1234567890")
					isEqualToString:@"Get the code for +1234567890 in the Anonymous Numbers section on Fragment."],
			"authenticationCodeTypeFragment must describe the code as sent to the Fragment number");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(type) isEqualToString:@"Get a code via Fragment"],
			"authenticationCodeTypeFragment's next-step title must offer to get a code via Fragment");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleForFirebase(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *android = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeFirebaseAndroid"}];
	TDAuthenticationCodeType *ios = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeFirebaseIos"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(android, @"+1234567890")
					isEqualToString:@"We've sent an SMS with an activation code to your phone +1234567890."],
			"authenticationCodeTypeFirebaseAndroid must describe the code the same as a plain SMS");
	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(ios, @"+1234567890")
					isEqualToString:@"We've sent an SMS with an activation code to your phone +1234567890."],
			"authenticationCodeTypeFirebaseIos must describe the code the same as a plain SMS");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(android) isEqualToString:@"Send code again"],
			"authenticationCodeTypeFirebaseAndroid is not one of the call/sms/telegram/fragment next-step groups, so its next-step title must be the generic \"Send code again\"");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleFallsBackForUnknownType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *type = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeSomeFutureKind"}];

	TGTestExpectTrue(&outcome,
			[TGAccountCodeDescription(type, @"+1234567890")
					isEqualToString:@"Enter the code you received."],
			"an unrecognised but named authentication code type must fall back to the generic instruction, not crash or return empty");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(type) isEqualToString:@"Send code again"],
			"an unrecognised but named authentication code type's next-step title must fall back to \"Send code again\"");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeDescriptionAndNextTitleFallsBackForNilType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGAccountCodeDescription(nil, nil) isEqualToString:@""],
			"a nil code type must flatten to an empty description, not crash");
	TGTestExpectTrue(&outcome, [TGAccountNextTitle(nil) isEqualToString:@""],
			"a nil code type must flatten to an empty next-step title, not crash");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestCodeLengthReadsTypedLength(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAuthenticationCodeType *sms = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeSms", @"length" : @5}];
	TDAuthenticationCodeType *call = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeCall", @"length" : @6}];
	TDAuthenticationCodeType *unknown = [TDAuthenticationCodeType objectWithJSON:@{@"@type" : @"authenticationCodeTypeSomeFutureKind"}];

	TGTestExpectEqualInteger(&outcome, TGAccountCodeLength(sms), 5,
			"an SMS code type must report the length TDLib sent");
	TGTestExpectEqualInteger(&outcome, TGAccountCodeLength(call), 6,
			"a call code type must report the length TDLib sent");
	TGTestExpectEqualInteger(&outcome, TGAccountCodeLength(unknown), 0,
			"an unknown code type must report no length, so the caller applies its default");
	TGTestExpectEqualInteger(&outcome, TGAccountCodeLength(nil), 0,
			"a nil code type must report no length");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestProfileAudioRowsReadFileAndTags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAudios *audios = [TDAudios objectWithJSON:@{
		@"@type" : @"audios",
		@"total_count" : @1,
		@"audios" : @[ @{
			@"@type" : @"audio",
			@"duration" : @180,
			@"title" : @"Song",
			@"performer" : @"Band",
			@"file_name" : @"song.mp3",
			@"mime_type" : @"audio/mpeg",
			@"audio" : @{@"@type" : @"file", @"id" : @31},
		} ],
	}];
	NSArray *rows = TGAccountProfileAudioRows(audios);

	TGTestExpectEqualInteger(&outcome, rows.count, 1, "every profile audio must produce one row");
	NSDictionary *row = rows.firstObject;
	TGTestExpectEqualInteger(&outcome, [row[@"fileId"] longLongValue], 31, "the audio row must carry the audio file id");
	TGTestExpectTrue(&outcome, [row[@"title"] isEqualToString:@"Song"], "the audio row must carry the title");
	TGTestExpectTrue(&outcome, [row[@"performer"] isEqualToString:@"Band"], "the audio row must carry the performer");
	TGTestExpectEqualInteger(&outcome, [row[@"duration"] integerValue], 180, "the audio row must carry the duration");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestGiftRowsPutPinnedFirst(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDReceivedGifts *gifts = [TDReceivedGifts objectWithJSON:@{
		@"@type" : @"receivedGifts",
		@"total_count" : @2,
		@"gifts" : @[
			@{
				@"@type" : @"receivedGift",
				@"received_gift_id" : @"r1",
				@"is_saved" : @NO,
				@"is_pinned" : @NO,
				@"gift" : @{@"@type" : @"sentGiftRegular", @"gift" : @{@"@type" : @"gift", @"star_count" : @25}},
			},
			@{
				@"@type" : @"receivedGift",
				@"received_gift_id" : @"r2",
				@"is_saved" : @YES,
				@"is_pinned" : @YES,
				@"gift" : @{
					@"@type" : @"sentGiftUpgraded",
					@"gift" : @{@"@type" : @"upgradedGift", @"title" : @"Cap", @"value_currency" : @"USD", @"value_amount" : @900},
				},
			},
		],
	}];
	NSArray *rows = TGAccountGiftRows(gifts);

	TGTestExpectEqualInteger(&outcome, rows.count, 2, "every received gift must produce one row");
	NSDictionary *pinned = rows.firstObject;
	NSDictionary *regular = rows.lastObject;
	TGTestExpectTrue(&outcome, [pinned[@"giftId"] isEqualToString:@"r2"], "the pinned gift must come first");
	TGTestExpectTrue(&outcome, [pinned[@"isUnique"] boolValue], "an upgraded gift must be marked unique");
	TGTestExpectTrue(&outcome, [pinned[@"title"] isEqualToString:@"Cap"], "a unique gift's title must come from the upgraded gift");
	TGTestExpectTrue(&outcome, [pinned[@"valueCurrency"] isEqualToString:@"USD"], "a unique gift must carry its value currency");
	TGTestExpectEqualInteger(&outcome, [pinned[@"valueAmount"] longLongValue], 900, "a unique gift must carry its value amount");
	TGTestExpectTrue(&outcome, [regular[@"giftId"] isEqualToString:@"r1"], "the unpinned gift must follow the pinned one");
	TGTestExpectTrue(&outcome, ![regular[@"isUnique"] boolValue], "a regular gift must not be marked unique");
	TGTestExpectEqualInteger(&outcome, [regular[@"starCount"] longLongValue], 25, "a regular gift must carry its star count");

	return outcome;
}
