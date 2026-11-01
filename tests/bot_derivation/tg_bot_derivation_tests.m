#import "tg_bot_derivation_tests.h"
#import "TDFixtures.h"
#import "../../src/TDLibClient/TGBotDerivation.h"
#import "../../src/Utilities/TGBotAdminRights.h"
#import "TDBotVerificationParameters.h"
#import "TDCallbackQueryAnswer.h"
#import "TDChat.h"
#import "TDChatAdministratorRights.h"
#import "TDInlineQueryResults.h"
#import "TDInternalLinkType.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDUser.h"
#import "TDUserFullInfo.h"

TGTestOutcome TGBotDerivationTestBotInfo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUserFullInfo *full = [TDUserFullInfo objectWithJSON:TDFixtureJSON(@"userFullInfo", @{
		@"bot_info" : TDFixtureJSON(@"botInfo", @{
			@"description" : @"A bot",
			@"short_description" : @"Short",
			@"commands" : @[
				TDFixtureJSON(@"botCommand", @{ @"command" : @"start", @"description" : @"Begin", @"is_ephemeral" : @NO}),
				TDFixtureJSON(@"botCommand", @{ @"command" : @"help", @"description" : @"Help", @"is_ephemeral" : @YES}),
			],
			@"menu_button" : TDFixtureJSON(@"botMenuButton", @{ @"text" : @"Open", @"url" : @"https://app.example"}),
		}),
	})];
	NSDictionary *info = TGBotInfoFromFullInfo(full);
	TGTestExpectTrue(&outcome, [info[@"description"] isEqualToString:@"A bot"],
			"the bot description is read from the bot info");
	TGTestExpectTrue(&outcome, [info[@"shortDescription"] isEqualToString:@"Short"],
			"the short description is read from the bot info");

	NSArray *commands = info[@"commands"];
	TGTestExpectEqualInteger(&outcome, commands.count, 2, "every bot command is kept in order");
	TGTestExpectTrue(&outcome, [commands[0][@"command"] isEqualToString:@"start"] && ![commands[0][@"isEphemeral"] boolValue],
			"a command carries its name and a false ephemeral flag");
	TGTestExpectTrue(&outcome, [commands[1][@"isEphemeral"] boolValue],
			"an ephemeral command is marked as ephemeral");
	TGTestExpectTrue(&outcome, [info[@"menuButtonText"] isEqualToString:@"Open"] &&
			[info[@"menuButtonUrl"] isEqualToString:@"https://app.example"],
			"the menu button text and url are read");

	TDUserFullInfo *human = [TDUserFullInfo objectWithJSON:TDFixtureJSON(@"userFullInfo", @{})];
	TGTestExpectTrue(&outcome, TGBotInfoFromFullInfo(human) == nil,
			"a user without bot info yields no bot info");
	TGTestExpectTrue(&outcome, TGBotInfoFromFullInfo(nil) == nil,
			"a missing user full info yields no bot info");
	TGTestExpectEqualInteger(&outcome, TGBotCommandsFromList(nil).count, 0,
			"a missing command list yields no commands");
	return outcome;
}

TGTestOutcome TGBotDerivationTestAdminRights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *rights = @{@"can_manage_chat" : @YES, @"can_invite_users" : @YES, @"is_anonymous" : @YES};
	TDChatAdministratorRights *typed = TGBotAdminRightsRequest(rights);
	TGTestExpectTrue(&outcome, typed.canManageChat && typed.canInviteUsers && typed.isAnonymous,
			"the requested rights are set on the typed rights");
	TGTestExpectTrue(&outcome, !typed.canChangeInfo && !typed.canPromoteMembers,
			"the rights that were not requested stay off");

	NSDictionary *back = TGBotAdminRightsDictionary(typed);
	TGTestExpectEqualInteger(&outcome, back.count, [TGBotAdminRightNames() count],
			"a dictionary built from typed rights has every administrator right");
	TGTestExpectTrue(&outcome, TGBotAdminRightsRequested(back),
			"a dictionary built from typed rights asks for rights");
	TGTestExpectTrue(&outcome, [back[@"can_manage_chat"] boolValue] && ![back[@"can_post_messages"] boolValue],
			"the dictionary keeps each right on its wire name");

	TGTestExpectTrue(&outcome, !TGBotAdminRightsRequested(TGBotAdminRightsDictionary(nil)),
			"a missing set of rights asks for nothing");
	TGTestExpectEqualInteger(&outcome, TGBotAdminRightsDictionary(nil).count, 0,
			"a missing set of typed rights gives an empty dictionary");
	return outcome;
}

TGTestOutcome TGBotDerivationTestStartLinkInfo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInternalLinkType *start = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypeBotStart", @{
		@"bot_username" : @"helper",
		@"start_parameter" : @"ref",
		@"autostart" : @YES,
	})];
	NSDictionary *startInfo = TGBotStartLinkInfo(start);
	TGTestExpectTrue(&outcome, [startInfo[@"username"] isEqualToString:@"helper"] &&
			[startInfo[@"parameter"] isEqualToString:@"ref"],
			"a bot start link carries the bot and its parameter");
	TGTestExpectTrue(&outcome, [startInfo[@"autostart"] boolValue] && ![startInfo[@"inGroup"] boolValue] &&
			![startInfo[@"inChannel"] boolValue],
			"a bot start link autostarts in a private chat");

	TDInternalLinkType *group = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypeBotStartInGroup", @{
		@"bot_username" : @"helper",
		@"start_parameter" : @"",
		@"administrator_rights" : TDFixtureJSON(@"chatAdministratorRights", @{ @"can_delete_messages" : @YES}),
	})];
	NSDictionary *groupInfo = TGBotStartLinkInfo(group);
	TGTestExpectTrue(&outcome, [groupInfo[@"inGroup"] boolValue] && ![groupInfo[@"inChannel"] boolValue],
			"a group start link is for a group");
	TGTestExpectTrue(&outcome, [groupInfo[@"administratorRights"][@"can_delete_messages"] boolValue],
			"a group start link carries the administrator rights it asks for");

	TDInternalLinkType *channel = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypeBotAddToChannel", @{
		@"bot_username" : @"helper",
		@"administrator_rights" : TDFixtureJSON(@"chatAdministratorRights", @{ @"can_post_messages" : @YES}),
	})];
	NSDictionary *channelInfo = TGBotStartLinkInfo(channel);
	TGTestExpectTrue(&outcome, [channelInfo[@"inChannel"] boolValue],
			"an add-to-channel link is for a channel");
	TGTestExpectEqualInteger(&outcome, [channelInfo[@"parameter"] length], 0,
			"an add-to-channel link has no start parameter");

	TDInternalLinkType *publicChat = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypePublicChat", @{
		@"chat_username" : @"durov",
	})];
	TGTestExpectTrue(&outcome, TGBotStartLinkInfo(publicChat) == nil,
			"a link that is not a bot start link yields no info");
	TGTestExpectTrue(&outcome, TGBotStartLinkInfo(nil) == nil,
			"a missing link type yields no info");
	return outcome;
}

TGTestOutcome TGBotDerivationTestInlineResults(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInlineQueryResults *results = [TDInlineQueryResults objectWithJSON:TDFixtureJSON(@"inlineQueryResults", @{
		@"inline_query_id" : @7,
		@"next_offset" : @"next",
		@"button" : TDFixtureJSON(@"inlineQueryResultsButton", @{
			@"text" : @"Start",
			@"type" : TDFixtureJSON(@"inlineQueryResultsButtonTypeStartBot", @{ @"parameter" : @"ref"}),
		}),
		@"results" : @[
			TDFixtureJSON(@"inlineQueryResultArticle", @{ @"id" : @"a1", @"url" : @"https://example",
				@"title" : @"Article", @"description" : @"About",
				@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @5})})}),
			TDFixtureJSON(@"inlineQueryResultPhoto", @{ @"id" : @"p1", @"title" : @"Photo",
				@"photo" : TDFixtureJSON(@"photo", @{ @"sizes" : @[
					TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @11})}),
					TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @12})}),
				]})}),
			TDFixtureJSON(@"inlineQueryResultSticker", @{ @"id" : @"s1",
				@"sticker" : TDFixtureJSON(@"sticker", @{ @"emoji" : @"smile",
					@"sticker" : TDFixtureJSON(@"file", @{ @"id" : @21}),
					@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @22})})})}),
			TDFixtureJSON(@"inlineQueryResultAudio", @{ @"id" : @"au1",
				@"audio" : TDFixtureJSON(@"audio", @{ @"title" : @"Song", @"performer" : @"Band",
					@"audio" : TDFixtureJSON(@"file", @{ @"id" : @31})})}),
			TDFixtureJSON(@"inlineQueryResultContact", @{ @"id" : @"c1",
				@"contact" : TDFixtureJSON(@"contact", @{ @"first_name" : @"Ann", @"last_name" : @"Lee",
					@"phone_number" : @"+1555"})}),
		],
	})];
	NSDictionary *flat = TGBotInlineQueryResults(results);
	TGTestExpectEqualLongLong(&outcome, [flat[@"queryId"] longLongValue], 7, "the inline query id is kept");
	TGTestExpectTrue(&outcome, [flat[@"nextOffset"] isEqualToString:@"next"], "the next offset is kept");
	TGTestExpectTrue(&outcome, [flat[@"buttonText"] isEqualToString:@"Start"] &&
			[flat[@"buttonParameter"] isEqualToString:@"ref"],
			"a start bot button carries its text and parameter");

	NSArray *list = flat[@"results"];
	TGTestExpectEqualInteger(&outcome, list.count, 5, "every inline result is kept in order");

	NSDictionary *article = list[0];
	TGTestExpectTrue(&outcome, [article[@"kind"] isEqualToString:@"article"] &&
			[article[@"url"] isEqualToString:@"https://example"],
			"an article keeps its url");
	TGTestExpectEqualLongLong(&outcome, [article[@"thumbId"] longLongValue], 5,
			"an article thumbnail is the thumbnail file");

	NSDictionary *photo = list[1];
	TGTestExpectEqualLongLong(&outcome, [photo[@"fileId"] longLongValue], 12,
			"a photo uses its largest size, which is the last");
	TGTestExpectEqualLongLong(&outcome, [photo[@"thumbId"] longLongValue], 12,
			"a photo without a thumbnail uses its file as the thumbnail");

	NSDictionary *sticker = list[2];
	TGTestExpectTrue(&outcome, [sticker[@"title"] isEqualToString:@"smile"], "a sticker title is its emoji");
	TGTestExpectEqualLongLong(&outcome, [sticker[@"fileId"] longLongValue], 21, "a sticker uses its sticker file");
	TGTestExpectEqualLongLong(&outcome, [sticker[@"thumbId"] longLongValue], 22, "a sticker uses its own thumbnail");

	NSDictionary *audio = list[3];
	TGTestExpectTrue(&outcome, [audio[@"title"] isEqualToString:@"Song"] && [audio[@"description"] isEqualToString:@"Band"],
			"an audio result shows its title and performer");

	NSDictionary *contact = list[4];
	TGTestExpectTrue(&outcome, [contact[@"title"] isEqualToString:@"Ann Lee"] &&
			[contact[@"description"] isEqualToString:@"+1555"],
			"a contact result shows its name and phone number");
	TGTestExpectTrue(&outcome, contact[@"fileId"] == nil, "a contact result has no file");

	TDInlineQueryResults *plain = [TDInlineQueryResults objectWithJSON:TDFixtureJSON(@"inlineQueryResults", @{ @"inline_query_id" : @8})];
	NSDictionary *plainFlat = TGBotInlineQueryResults(plain);
	TGTestExpectTrue(&outcome, [plainFlat[@"buttonText"] length] == 0 && [plainFlat[@"results"] count] == 0,
			"without a button or results the query has no text and no results");
	return outcome;
}

TGTestOutcome TGBotDerivationTestVerification(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBotVerificationParameters *parameters = [TDBotVerificationParameters objectWithJSON:TDFixtureJSON(@"botVerificationParameters", @{
		@"organization_name" : @"Org",
		@"can_set_custom_description" : @YES,
		@"default_custom_description" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Default"}),
	})];
	NSDictionary *info = TGBotVerificationParameters(parameters);
	TGTestExpectTrue(&outcome, [info[@"organizationName"] isEqualToString:@"Org"],
			"the verification organization is kept");
	TGTestExpectTrue(&outcome, [info[@"canSetCustomDescription"] boolValue],
			"the custom description permission is kept");
	TGTestExpectTrue(&outcome, [info[@"defaultCustomDescription"] isEqualToString:@"Default"],
			"the default description is the formatted text");
	TGTestExpectTrue(&outcome, TGBotVerificationParameters(nil) == nil,
			"a bot without verification parameters yields none");

	TDChat *user = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @9, @"title" : @"Bob",
		@"type" : TDFixtureJSON(@"chatTypePrivate", @{ @"user_id" : @9}),
	})];
	NSDictionary *userTarget = TGBotVerificationTarget(user);
	TGTestExpectEqualLongLong(&outcome, [userTarget[@"targetId"] longLongValue], 9,
			"a private chat targets its user");
	TGTestExpectTrue(&outcome, ![userTarget[@"isChat"] boolValue] && [userTarget[@"displayName"] isEqualToString:@"Bob"],
			"a user target is not a chat and shows the chat title");

	TDChat *group = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @-100123, @"title" : @"Group",
		@"type" : TDFixtureJSON(@"chatTypeSupergroup", @{ @"supergroup_id" : @123, @"is_channel" : @NO}),
	})];
	NSDictionary *groupTarget = TGBotVerificationTarget(group);
	TGTestExpectTrue(&outcome, [groupTarget[@"isChat"] boolValue], "a supergroup target is a chat");
	TGTestExpectEqualLongLong(&outcome, [groupTarget[@"targetId"] longLongValue], -100123,
			"a chat target is the chat id");

	TDChat *secret = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @5, @"title" : @"Secret",
		@"type" : TDFixtureJSON(@"chatTypeSecret", @{ @"secret_chat_id" : @1, @"user_id" : @9}),
	})];
	TGTestExpectTrue(&outcome, TGBotVerificationTarget(secret) == nil,
			"a secret chat cannot be a verification target");

	TDMessageSender *chatSender = TGBotVerifiedSender(-100123, YES);
	TGTestExpectTrue(&outcome, [chatSender isKindOfClass:TDMessageSenderChat.class],
			"a chat target is sent as a chat sender");
	TDMessageSender *userSender = TGBotVerifiedSender(9, NO);
	TGTestExpectTrue(&outcome, [userSender isKindOfClass:TDMessageSenderUser.class],
			"a user target is sent as a user sender");
	return outcome;
}

TGTestOutcome TGBotDerivationTestUserSummary(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUser *user = [TDUser objectWithJSON:TDFixtureJSON(@"user", @{
		@"id" : @9,
		@"first_name" : @"Bob",
		@"last_name" : @"  ",
		@"usernames" : TDFixtureJSON(@"usernames", @{ @"active_usernames" : @[@"bob", @"robert"]}),
	})];
	NSDictionary *summary = TGBotUserSummary(user);
	TGTestExpectEqualLongLong(&outcome, [summary[@"id"] longLongValue], 9, "a user summary keeps the user id");
	TGTestExpectTrue(&outcome, [summary[@"name"] isEqualToString:@"Bob"], "a user summary trims the blank last name");
	TGTestExpectTrue(&outcome, [summary[@"username"] isEqualToString:@"bob"],
			"a user summary uses the first active username");
	TGTestExpectTrue(&outcome, [TGBotUsername(user) isEqualToString:@"bob"],
			"the username is the first active one");

	TDUser *bare = [TDUser objectWithJSON:TDFixtureJSON(@"user", @{ @"id" : @10, @"first_name" : @"Ann", @"last_name" : @"Lee"})];
	TGTestExpectTrue(&outcome, [TGBotUsername(bare) length] == 0,
			"a user without usernames has an empty username");
	TGTestExpectTrue(&outcome, [TGBotUserSummary(bare)[@"name"] isEqualToString:@"Ann Lee"],
			"a user summary joins the first and last names");
	return outcome;
}

TGTestOutcome TGBotDerivationTestCallbackAnswer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDCallbackQueryAnswer *answer = [TDCallbackQueryAnswer objectWithJSON:TDFixtureJSON(@"callbackQueryAnswer", @{
		@"text" : @"Done",
		@"show_alert" : @YES,
		@"url" : @"",
	})];
	NSDictionary *flat = TGBotCallbackAnswer(answer);
	TGTestExpectTrue(&outcome, [flat[@"text"] isEqualToString:@"Done"] && [flat[@"showAlert"] boolValue],
			"an answer keeps its text and alert flag");
	TGTestExpectEqualInteger(&outcome, [flat[@"url"] length], 0, "an answer without a url has an empty url");
	TGTestExpectTrue(&outcome, TGBotCallbackAnswer(nil) == nil, "a missing answer yields no answer");
	return outcome;
}
