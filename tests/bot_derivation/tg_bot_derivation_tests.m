#import "tg_bot_derivation_tests.h"
#import "TDFixtures.h"
#import "../../src/TDLibClient/TGBotDerivation.h"
#import "../../src/TDLibClient/TGBotStartLink.h"
#import "../../src/Utilities/TGBotAdminRights.h"
#import "../../src/Views/TGInlineResultItem.h"
#import "TDBotCommand.h"
#import "TDChat.h"
#import "TDChatAdministratorRights.h"
#import "TDError.h"
#import "TDInlineQueryResults.h"
#import "TDInternalLinkType.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDUser.h"

TGTestOutcome TGBotDerivationTestCommands(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBotCommand *start = [TDBotCommand objectWithJSON:TDFixtureJSON(@"botCommand", @{ @"command" : @"start", @"description" : @"Begin", @"is_ephemeral" : @NO})];
	TDBotCommand *help = [TDBotCommand objectWithJSON:TDFixtureJSON(@"botCommand", @{ @"command" : @"help", @"description" : @"Help", @"is_ephemeral" : @YES})];
	NSArray *commands = TGBotCommandsFromList(@[ start, help ]);
	TGTestExpectEqualInteger(&outcome, commands.count, 2, "every bot command is kept in order");
	TGTestExpectTrue(&outcome, [commands[0][@"command"] isEqualToString:@"start"] && ![commands[0][@"isEphemeral"] boolValue],
			"a command carries its name and a false ephemeral flag");
	TGTestExpectTrue(&outcome, [commands[1][@"isEphemeral"] boolValue],
			"an ephemeral command is marked as ephemeral");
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

TGTestOutcome TGBotDerivationTestStartLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInternalLinkType *start = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypeBotStart", @{
		@"bot_username" : @"helper",
		@"start_parameter" : @"ref",
		@"autostart" : @YES,
	})];
	TGBotStartLink *startLink = [TGBotStartLink linkForType:start];
	TGTestExpectTrue(&outcome, startLink.kind == TGBotStartLinkKindPrivate,
			"a bot start link is for a private chat");
	TGTestExpectTrue(&outcome, [startLink.username isEqualToString:@"helper"] && [startLink.parameter isEqualToString:@"ref"],
			"a bot start link carries the bot and its parameter");
	TGTestExpectTrue(&outcome, startLink.autostart, "a bot start link autostarts");

	TDInternalLinkType *group = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypeBotStartInGroup", @{
		@"bot_username" : @"helper",
		@"start_parameter" : @"",
		@"administrator_rights" : TDFixtureJSON(@"chatAdministratorRights", @{ @"can_delete_messages" : @YES}),
	})];
	TGBotStartLink *groupLink = [TGBotStartLink linkForType:group];
	TGTestExpectTrue(&outcome, groupLink.kind == TGBotStartLinkKindGroup, "a group start link is for a group");
	TGTestExpectTrue(&outcome, groupLink.administratorRights.canDeleteMessages,
			"a group start link carries the administrator rights it asks for");

	TDInternalLinkType *channel = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypeBotAddToChannel", @{
		@"bot_username" : @"helper",
		@"administrator_rights" : TDFixtureJSON(@"chatAdministratorRights", @{ @"can_post_messages" : @YES}),
	})];
	TGBotStartLink *channelLink = [TGBotStartLink linkForType:channel];
	TGTestExpectTrue(&outcome, channelLink.kind == TGBotStartLinkKindChannel, "an add-to-channel link is for a channel");
	TGTestExpectTrue(&outcome, channelLink.administratorRights.canPostMessages,
			"an add-to-channel link carries the administrator rights it asks for");
	TGTestExpectTrue(&outcome, channelLink.parameter == nil, "an add-to-channel link has no start parameter");

	TDInternalLinkType *publicChat = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypePublicChat", @{
		@"chat_username" : @"durov",
	})];
	TGTestExpectTrue(&outcome, [TGBotStartLink linkForType:publicChat] == nil,
			"a link that is not a bot start link yields no start link");
	TGTestExpectTrue(&outcome, [TGBotStartLink linkForType:nil] == nil,
			"a missing link type yields no start link");
	return outcome;
}

TGTestOutcome TGBotDerivationTestInlineResults(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInlineQueryResults *results = [TDInlineQueryResults objectWithJSON:TDFixtureJSON(@"inlineQueryResults", @{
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
					@"format" : TDFixtureJSON(@"stickerFormatTgs", @{}),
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
	NSArray<TGInlineResultItem *> *list = [TGInlineResultItem itemsForResults:results.results];
	TGTestExpectEqualInteger(&outcome, list.count, 5, "every inline result is kept in order");

	TGInlineResultItem *article = list[0];
	TGTestExpectTrue(&outcome, article.kind == TDInlineQueryResultKindInlineQueryResultArticle &&
			[article.identifier isEqualToString:@"a1"] && [article.detail isEqualToString:@"About"],
			"an article keeps its id and description");
	TGTestExpectEqualLongLong(&outcome, [article.thumbnailFileId longLongValue], 5,
			"an article thumbnail is the thumbnail file");
	TGTestExpectTrue(&outcome, article.fileId == nil, "an article has no file of its own");

	TGInlineResultItem *photo = list[1];
	TGTestExpectEqualLongLong(&outcome, [photo.fileId longLongValue], 12,
			"a photo uses its largest size, which is the last");
	TGTestExpectEqualLongLong(&outcome, [photo.thumbnailFileId longLongValue], 12,
			"a photo without a thumbnail uses its file as the thumbnail");

	TGInlineResultItem *sticker = list[2];
	TGTestExpectTrue(&outcome, [sticker.title isEqualToString:@"smile"], "a sticker title is its emoji");
	TGTestExpectEqualLongLong(&outcome, [sticker.fileId longLongValue], 21, "a sticker uses its sticker file");
	TGTestExpectEqualLongLong(&outcome, [sticker.thumbnailFileId longLongValue], 22, "an animated sticker uses its own thumbnail");

	TGInlineResultItem *audio = list[3];
	TGTestExpectTrue(&outcome, [audio.title isEqualToString:@"Song"] && [audio.detail isEqualToString:@"Band"],
			"an audio result shows its title and performer");
	TGTestExpectEqualLongLong(&outcome, [audio.fileId longLongValue], 31, "an audio result uses its audio file");

	TGInlineResultItem *contact = list[4];
	TGTestExpectTrue(&outcome, [contact.title isEqualToString:@"Ann Lee"] && [contact.detail isEqualToString:@"+1555"],
			"a contact result shows its name and phone number");
	TGTestExpectTrue(&outcome, contact.fileId == nil && contact.thumbnailFileId == nil, "a contact result has no file");

	TDInlineQueryResults *firstOnly = [TDInlineQueryResults objectWithJSON:TDFixtureJSON(@"inlineQueryResults", @{
		@"results" : @[
			TDFixtureJSON(@"inlineQueryResultContact", @{ @"id" : @"c2",
				@"contact" : TDFixtureJSON(@"contact", @{ @"first_name" : @"Ann", @"phone_number" : @"+1"})}),
		],
	})];
	TGInlineResultItem *bare = [TGInlineResultItem itemsForResults:firstOnly.results].firstObject;
	TGTestExpectTrue(&outcome, [bare.title isEqualToString:@"Ann"],
			"a contact without a last name shows only its first name");

	TDInlineQueryResults *plain = [TDInlineQueryResults objectWithJSON:TDFixtureJSON(@"inlineQueryResults", @{ @"inline_query_id" : @8})];
	TGTestExpectEqualInteger(&outcome, [TGInlineResultItem itemsForResults:plain.results].count, 0,
			"a query without results has no items");
	TGTestExpectEqualInteger(&outcome, [TGInlineResultItem itemsForResults:nil].count, 0,
			"a missing result list has no items");
	return outcome;
}

TGTestOutcome TGBotDerivationTestVerificationTargets(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *user = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @9, @"title" : @"Bob",
		@"type" : TDFixtureJSON(@"chatTypePrivate", @{ @"user_id" : @9}),
	})];
	TGTestExpectEqualLongLong(&outcome, TGBotVerificationTargetId(user), 9, "a private chat targets its user");
	TGTestExpectTrue(&outcome, !TGBotVerificationTargetIsChat(user), "a user target is not a chat");
	TGTestExpectEqualLongLong(&outcome, TGBotPrivateUserId(user), 9, "a private chat is the user it is with");

	TDChat *group = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @-100123, @"title" : @"Group",
		@"type" : TDFixtureJSON(@"chatTypeSupergroup", @{ @"supergroup_id" : @123, @"is_channel" : @NO}),
	})];
	TGTestExpectTrue(&outcome, TGBotVerificationTargetIsChat(group), "a supergroup target is a chat");
	TGTestExpectEqualLongLong(&outcome, TGBotVerificationTargetId(group), -100123, "a chat target is the chat id");
	TGTestExpectEqualLongLong(&outcome, TGBotPrivateUserId(group), 0, "a supergroup is not a private chat");

	TDChat *secret = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{ @"id" : @5, @"title" : @"Secret",
		@"type" : TDFixtureJSON(@"chatTypeSecret", @{ @"secret_chat_id" : @1, @"user_id" : @9}),
	})];
	TGTestExpectEqualLongLong(&outcome, TGBotVerificationTargetId(secret), 0,
			"a secret chat cannot be a verification target");
	TGTestExpectTrue(&outcome, !TGBotVerificationTargetIsChat(secret), "a secret chat is not a chat target");

	TGTestExpectEqualLongLong(&outcome, TGBotVerificationTargetId(nil), 0, "a missing chat is no verification target");
	TGTestExpectTrue(&outcome, !TGBotVerificationTargetIsChat(nil), "a missing chat is not a chat target");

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

TGTestOutcome TGBotDerivationTestFailures(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *notFound = TGBotsFailure(@"notFound");
	TGTestExpectEqualInteger(&outcome, notFound.code, 400, "a bot failure is a 400 error");
	TGTestExpectTrue(&outcome, [notFound.message isEqualToString:@"notFound"], "a bot failure carries its reason");
	return outcome;
}
