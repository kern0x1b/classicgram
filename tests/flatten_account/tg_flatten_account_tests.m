#import "tg_flatten_account_tests.h"
#import "../../src/TDLibClient/TGAccountDerivation.h"
#import "TDAuthenticationCodeType.h"
#import "TDChatPhotos.h"
#import "TDAudios.h"
#import "TDReceivedGifts.h"
#import "TDUser.h"
#import "TDUserFullInfo.h"
#import "TDUsernames.h"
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

TGTestOutcome TGFlattenAccountTestUserRowComposesNameAndFileIds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *user = [TDUser objectWithJSON:@{
		@"@type" : @"user",
		@"id" : @42,
		@"first_name" : @"Ada",
		@"last_name" : @"Lovelace",
		@"phone_number" : @"+1234567890",
		@"is_premium" : @YES,
		@"usernames" : @{
			@"@type" : @"usernames",
			@"editable_username" : @"ada",
			@"active_usernames" : @[ @"ada" ],
			@"disabled_usernames" : @[],
			@"collectible_usernames" : @[],
		},
		@"verification_status" : @{@"@type" : @"verificationStatus", @"is_verified" : @YES},
		@"profile_photo" : @{
			@"@type" : @"profilePhoto",
			@"id" : @7,
			@"small" : @{@"@type" : @"file", @"id" : @11},
			@"big" : @{@"@type" : @"file", @"id" : @12},
		},
	}];
	NSDictionary *row = TGAccountUserRow(user);

	TGTestExpectEqualInteger(&outcome, [row[@"id"] longLongValue], 42,
			"the user row must carry the TDLib user id");
	TGTestExpectTrue(&outcome, [row[@"name"] isEqualToString:@"Ada Lovelace"],
			"the user row's name must join first and last name with a space");
	TGTestExpectTrue(&outcome, [row[@"username"] isEqualToString:@"ada"],
			"the user row's username must be the editable username");
	TGTestExpectTrue(&outcome, [row[@"phoneNumber"] isEqualToString:@"+1234567890"],
			"the user row's phone number must come from the user");
	TGTestExpectTrue(&outcome, [row[@"isPremium"] boolValue], "the user row must report premium status");
	TGTestExpectTrue(&outcome, [row[@"isVerified"] boolValue], "the user row must report verification status");
	TGTestExpectEqualInteger(&outcome, [row[@"smallFileId"] longLongValue], 11,
			"the user row's small file id must come from the profile photo's small file");
	TGTestExpectEqualInteger(&outcome, [row[@"bigFileId"] longLongValue], 12,
			"the user row's big file id must come from the profile photo's big file");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestUserRowIsNilWithoutUser(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGAccountUserRow(nil) == nil,
			"a nil user must produce no row, not a row of empty values");
	TGTestExpectTrue(&outcome, TGAccountProfileRow(nil, nil) == nil,
			"a nil user must produce no profile row, even with full info");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestProfileRowAddsBioBirthdayAndPersonalChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *user = [TDUser objectWithJSON:@{@"@type" : @"user", @"id" : @42, @"first_name" : @"Ada"}];
	TDUserFullInfo *fullInfo = [TDUserFullInfo objectWithJSON:@{
		@"@type" : @"userFullInfo",
		@"bio" : @{@"@type" : @"formattedText", @"text" : @"Hello"},
		@"birthdate" : @{@"@type" : @"birthdate", @"day" : @3, @"month" : @4, @"year" : @1990},
		@"personal_chat_id" : @99,
	}];
	NSDictionary *row = TGAccountProfileRow(user, fullInfo);

	TGTestExpectTrue(&outcome, [row[@"bio"] isEqualToString:@"Hello"], "the profile row must carry the bio text");
	TGTestExpectEqualInteger(&outcome, [row[@"birthdayDay"] integerValue], 3, "the profile row must carry the birthday day");
	TGTestExpectEqualInteger(&outcome, [row[@"birthdayMonth"] integerValue], 4, "the profile row must carry the birthday month");
	TGTestExpectEqualInteger(&outcome, [row[@"birthdayYear"] integerValue], 1990, "the profile row must carry the birthday year");
	TGTestExpectEqualInteger(&outcome, [row[@"personalChatId"] longLongValue], 99,
			"the profile row must carry the personal chat id");
	TGTestExpectTrue(&outcome, [row[@"name"] isEqualToString:@"Ada"], "the profile row must keep the user's name fields");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestUsernamesRowReadsEditableActiveAndDisabled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUsernames *usernames = [TDUsernames objectWithJSON:@{
		@"@type" : @"usernames",
		@"editable_username" : @"ada",
		@"active_usernames" : @[ @"ada", @"lovelace" ],
		@"disabled_usernames" : @[ @"old" ],
		@"collectible_usernames" : @[],
	}];
	NSDictionary *row = TGAccountUsernamesRow(usernames);

	TGTestExpectTrue(&outcome, [row[@"editable"] isEqualToString:@"ada"], "the usernames row must carry the editable username");
	TGTestExpectEqualInteger(&outcome, [row[@"active"] count], 2, "the usernames row must carry every active username");
	TGTestExpectEqualInteger(&outcome, [row[@"disabled"] count], 1, "the usernames row must carry every disabled username");

	return outcome;
}

TGTestOutcome TGFlattenAccountTestProfilePhotoRowsPickLargestAndSmallestSizes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatPhotos *photos = [TDChatPhotos objectWithJSON:@{
		@"@type" : @"chatPhotos",
		@"total_count" : @1,
		@"photos" : @[ @{
			@"@type" : @"chatPhoto",
			@"id" : @5,
			@"added_date" : @1000,
			@"sizes" : @[
				@{@"@type" : @"photoSize", @"type" : @"s", @"photo" : @{@"@type" : @"file", @"id" : @21}, @"width" : @90, @"height" : @90, @"progressive_sizes" : @[]},
				@{@"@type" : @"photoSize", @"type" : @"x", @"photo" : @{@"@type" : @"file", @"id" : @22}, @"width" : @640, @"height" : @640, @"progressive_sizes" : @[]},
			],
		} ],
	}];
	NSArray *rows = TGAccountProfilePhotoRows(photos);

	TGTestExpectEqualInteger(&outcome, rows.count, 1, "every profile photo must produce one row");
	NSDictionary *row = rows.firstObject;
	TGTestExpectEqualInteger(&outcome, [row[@"id"] longLongValue], 5, "the photo row must carry the photo id");
	TGTestExpectEqualInteger(&outcome, [row[@"fileId"] longLongValue], 22,
			"the photo row's full-size file must be the widest size");
	TGTestExpectEqualInteger(&outcome, [row[@"smallFileId"] longLongValue], 21,
			"the photo row's small file must be the narrowest size");
	TGTestExpectEqualInteger(&outcome, [row[@"date"] integerValue], 1000, "the photo row must carry the added date");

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
