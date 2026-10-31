#import "tg_service_shared_line_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGServiceSharedLine.h"
#import "TDLib.h"

static TDMessageContent *TGSharedLineTestContent(NSDictionary *json) {
	return [TDMessageContent objectWithJSON:json];
}

TGTestOutcome TGServiceSharedLineTestSharingWithABotReadsAsASentence(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *oneUser = TDFixtureJSON(@"messageUsersShared", @{
		@"users" : @[ TDFixtureJSON(@"sharedUser", @{ @"first_name" : @"Marianna", @"last_name" : @"K"}) ]});
	TGTestExpectTrue(&outcome,
		[TGServiceSharedLine(TGSharedLineTestContent(oneUser), @"Photo Bot")
			isEqualToString:@"You shared Marianna K with Photo Bot."],
		"sharing a contact with a bot says who was shared and with whom, rather than telling "
		"the reader their Telegram is too old");
	TGTestExpectTrue(&outcome,
		[TGServiceSharedLine(TGSharedLineTestContent(TDFixtureJSON(@"messageUsersShared", @{
			@"users" : @[ TDFixtureJSON(@"sharedUser", @{ @"first_name" : @"A"}),
				TDFixtureJSON(@"sharedUser", @{ @"username" : @"bee"}) ]})),
			@"Photo Bot")
			isEqualToString:@"You shared A, @bee with Photo Bot."],
		"several people are listed, and someone with no name at all is named by username");
	TGTestExpectTrue(&outcome,
		[TGServiceSharedLine(TGSharedLineTestContent(TDFixtureJSON(@"messageChatShared", @{
			@"chat" : TDFixtureJSON(@"sharedChat", @{ @"title" : @"Photo Club"})})),
			@"Photo Bot")
			isEqualToString:@"You shared Photo Club with Photo Bot."],
		"a shared chat reads the same way");
	TGTestExpectTrue(&outcome,
		[TGServiceSharedLine(TGSharedLineTestContent(oneUser), nil)
			isEqualToString:@"You shared Marianna K with the bot."],
		"with no bot name to hand the line still reads as a sentence");

	NSDictionary *webApp = TDFixtureJSON(@"messageBotWriteAccessAllowed", @{
		@"reason" : TDFixtureJSON(@"botWriteAccessAllowReasonLaunchedWebApp", @{})});
	TGTestExpectTrue(&outcome,
		[TGServiceSharedLine(TGSharedLineTestContent(webApp), @"Photo Bot")
			isEqualToString:@"You allowed this bot to message you in the app."],
		"allowing a bot to write says which way it was allowed");
	NSDictionary *website = TDFixtureJSON(@"messageBotWriteAccessAllowed", @{
		@"reason" : TDFixtureJSON(@"botWriteAccessAllowReasonConnectedWebsite", @{
			@"domain_name" : @"example.org"})});
	TGTestExpectTrue(&outcome,
		[TGServiceSharedLine(TGSharedLineTestContent(website), nil)
			isEqualToString:@"You allowed this bot to message you when you logged in on example.org."],
		"a website reason names the site");
	TGTestExpectTrue(&outcome,
		[TGServiceSharedLine(TGSharedLineTestContent(TDFixtureJSON(@"messageBotWriteAccessAllowed", @{})), nil)
			isEqualToString:@"You allowed this bot to message you when you added it to your attachment menu."],
		"a reason TDLib did not send falls back to the attachment-menu wording rather than "
		"to nothing");

	TGTestExpectTrue(&outcome,
		TGServiceSharedLine(TGSharedLineTestContent(TDFixtureJSON(@"messageUsersShared", @{})), @"Bot") == nil,
		"a shared-users message with nobody in it is left to the caller");
	TGTestExpectTrue(&outcome,
		TGServiceSharedLine(TGSharedLineTestContent(TDFixtureJSON(@"messageText", @{})), @"Bot") == nil,
		"an ordinary message is not a service line");
	TGTestExpectTrue(&outcome, TGServiceSharedLine(nil, @"Bot") == nil,
		"no content at all is not a crash");

	return outcome;
}
