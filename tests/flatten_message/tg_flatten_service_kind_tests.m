#import "tg_flatten_service_kind_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGFlattenMessages.h"
#import "../../src/Wire/Message/TGMessageModel.h"
#import "../../src/Wire/Message/TGMessageMedia.h"
#import "../support/tg_flatten_message_fixture.h"
#import "TDLib.h"

static NSDictionary *TGFlattenServiceKindTestFlat(NSDictionary *content, int64_t senderUserId, int64_t chatId, BOOL outgoing) {
	NSDictionary *message = TDFixtureJSON(@"message", @{
		@"id" : @5000000100,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @(senderUserId)}),
		@"chat_id" : @(chatId),
		@"is_outgoing" : @(outgoing),
		@"date" : @1700000100,
		@"content" : content,
	});
	return TGFlattenMessage(message, TGFlattenMessageFixtureContext());
}

static NSString *TGFlattenServiceKindTestText(NSDictionary *content, int64_t senderUserId, int64_t chatId, BOOL outgoing) {
	return TGFlattenMessageFixturePresentation(TGFlattenServiceKindTestFlat(content, senderUserId, chatId, outgoing)).text;
}

TGTestOutcome TGFlattenServiceKindTestBasicGroupChatCreate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *titled = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageBasicGroupChatCreate", @{
		@"title" : @"Weekend",
		@"member_user_ids" : @[ @1001, @1002 ],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [titled isEqualToString:@"Alice created the group \"Weekend\""],
		"a basic group created with a title must name the title and its creator");

	NSString *untitled = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageBasicGroupChatCreate", @{
		@"title" : @"",
		@"member_user_ids" : @[],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [untitled isEqualToString:@"Alice created a group"],
		"a basic group created without a title must fall back to the untitled creation line");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSupergroupChatCreate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *group = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSupergroupChatCreate", @{
		@"title" : @"Weekend",
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [group isEqualToString:@"Alice created the group \"Weekend\""],
		"a supergroup created with a title must name the title and its creator");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSupergroupChatCreate", @{
		@"title" : @"News",
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel isEqualToString:@"Channel created"],
		"a supergroup created as a channel must read as a channel creation");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatChangeTitle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *group = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatChangeTitle", @{
		@"title" : @"Weekend plans",
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [group isEqualToString:@"Alice changed group name to \"Weekend plans\""],
		"a group renamed by a named actor must read as the actor changing the group name");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatChangeTitle", @{
		@"title" : @"Weekend plans",
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel hasPrefix:@"Channel renamed to \"Weekend plans\""],
		"a channel renamed must read as the channel being renamed to the new title");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatChangePhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messageChatChangePhoto", @{
		@"photo" : TDFixtureJSON(@"chatPhoto", @{
			@"sizes" : @[
				TDFixtureJSON(@"photoSize", @{
					@"type" : @"m",
					@"photo" : TDFixtureJSON(@"file", @{ @"id" : @333}),
					@"width" : @160,
					@"height" : @160}),
			],
		}),
	});
	NSDictionary *flat = TGFlattenServiceKindTestFlat(content, 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"Alice changed group photo"],
		"a group photo change by a named actor must read as the actor changing the group photo");
	TDMessage *typedPhoto = [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{ @"content" : content})];
	TGTestExpectEqualLongLong(&outcome, [TGMessageMedia mediaOf:typedPhoto].thumbnailFileId.longLongValue, 333,
		"the new chat photo's file id must carry through as the service message's photoId");

	NSString *channel = TGFlattenServiceKindTestText(content, 1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel isEqualToString:@"Channel photo updated"],
		"a channel photo change must read as the channel photo being updated");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatDeletePhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *group = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatDeletePhoto", @{}), 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [group isEqualToString:@"Alice removed group photo"],
		"a group photo removal by a named actor must name the actor");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatDeletePhoto", @{}), 1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel isEqualToString:@"Channel photo removed"],
		"a channel photo removal must read as the channel photo being removed");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatAddMembers(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *invite = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatAddMembers", @{
		@"member_user_ids" : @[ @1002 ],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [invite isEqualToString:@"Alice invited Bob"],
		"adding someone other than the sender must read as an invite, naming the invited user");

	NSString *selfJoin = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatAddMembers", @{
		@"member_user_ids" : @[ @1001 ],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [selfJoin isEqualToString:@"Alice joined the group"],
		"a sender adding only themselves must read as a join");

	NSString *channelJoin = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatAddMembers", @{
		@"member_user_ids" : @[ @1001 ],
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channelJoin isEqualToString:@"Alice joined the channel"],
		"a sender joining a channel must read as joining the channel");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatDeleteMember(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *kicked = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatDeleteMember", @{
		@"user_id" : @1002,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [kicked isEqualToString:@"Alice removed Bob"],
		"removing someone else must read as the actor removing that user");

	NSString *left = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatDeleteMember", @{
		@"user_id" : @1001,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [left isEqualToString:@"Alice left the group"],
		"a member removing themselves must read as leaving the group");

	NSString *channelLeft = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatDeleteMember", @{
		@"user_id" : @1001,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channelLeft isEqualToString:@"Alice left the channel"],
		"a subscriber removing themselves from a channel must read as leaving the channel");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatJoinByLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *other = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatJoinByLink", @{}), 1002, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Bob joined the group via invite link"],
		"someone else joining by invite link must name them");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatJoinByLink", @{}), 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You joined the group via invite link"],
		"the current user joining by invite link must read in the second person");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatJoinByRequest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *other = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatJoinByRequest", @{}), 1002, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Bob was accepted to the group chat"],
		"someone else's accepted join request must name them");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatJoinByRequest", @{}), 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"Your request to join the group was approved"],
		"the current user's approved join request to a group must read in the second person");

	NSString *channelMine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatJoinByRequest", @{}), 1001, 3001, YES);
	TGTestExpectTrue(&outcome, [channelMine isEqualToString:@"Your request to join the channel was approved"],
		"the current user's approved join request to a channel must read as a channel approval");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatUpgradeTo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatUpgradeTo", @{
		@"supergroup_id" : @3001,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"This message is not supported on your version of Telegram. Please update to the latest version."],
		"a group upgrade marker has no service line, so it flattens to the generic unsupported text; the chat screen hides the marker itself");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatUpgradeFrom(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatUpgradeFrom", @{
		@"title" : @"Old group",
		@"basic_group_id" : @2001,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"This message is not supported on your version of Telegram. Please update to the latest version."],
		"a supergroup upgraded from a basic group has no service line, so it flattens to the generic unsupported text; the chat screen hides the marker itself");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatOwnerLeft(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatOwnerLeft", @{
		@"new_owner_user_id" : @1002,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Bob will become the new main admin in 7 days if Alice does not return."],
		"the owner leaving must name the user who inherits ownership, with the owner's return window");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatOwnerChanged(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatOwnerChanged", @{
		@"new_owner_user_id" : @1002,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Alice has transferred ownership of the group to Bob."],
		"an ownership transfer must name the old owner and the new one");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatHasProtectedContentToggled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *protectedOn = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatHasProtectedContentToggled", @{
		@"request_message_id" : @5000000050,
		@"old_has_protected_content" : @NO,
		@"new_has_protected_content" : @YES,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [protectedOn isEqualToString:@"Alice disabled sharing in this chat"],
		"turning protected content on must read as the actor disabling sharing");

	NSString *protectedOff = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatHasProtectedContentToggled", @{
		@"request_message_id" : @5000000050,
		@"old_has_protected_content" : @YES,
		@"new_has_protected_content" : @NO,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [protectedOff isEqualToString:@"Alice enabled sharing in this chat"],
		"turning protected content off must read as the actor enabling sharing");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatHasProtectedContentToggled", @{
		@"request_message_id" : @5000000050,
		@"old_has_protected_content" : @NO,
		@"new_has_protected_content" : @YES,
	}),
		1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You disabled sharing in this chat"],
		"the current user turning protected content on must read in the second person");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatHasProtectedContentDisableRequested(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *other = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatHasProtectedContentDisableRequested", @{
		@"is_expired" : @NO,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Alice would like to enable sharing in this chat"],
		"a sharing-enable request from another member must name the requester");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatHasProtectedContentDisableRequested", @{
		@"is_expired" : @NO,
	}),
		1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You suggested enabling sharing in this chat"],
		"the current user's sharing-enable request must read in the second person");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatAddedToCommunity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *other = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatAddedToCommunity", @{
		@"community_id" : @3001,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Alice added this group to News Channel community"],
		"a group added to a community by another member must name the actor and the community");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatAddedToCommunity", @{
		@"community_id" : @3001,
	}),
		1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You added this group to News Channel community"],
		"the current user adding a group to a community must read in the second person");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatAddedToCommunity", @{
		@"community_id" : @3001,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel isEqualToString:@"The channel was added to News Channel community"],
		"a channel added to a community must read as the channel being added");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatRemovedFromCommunity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *other = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatRemovedFromCommunity", @{}), 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Alice removed this group from a community"],
		"a group removed from a community by another member must name the actor");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatRemovedFromCommunity", @{}), 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You removed this group from a community"],
		"the current user removing a group from a community must read in the second person");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatRemovedFromCommunity", @{}), 1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel isEqualToString:@"The channel was removed from a community"],
		"a channel removed from a community must read as the channel being removed");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPinMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGFlattenServiceKindTestFlat(TDFixtureJSON(@"messagePinMessage", @{
		@"message_id" : @5000000000,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"Alice pinned a message"],
		"a pin action with no resolved target must fall back to the generic pinned wording");
	TGTestExpectEqualLongLong(&outcome, [TGMessagePinnedTargetId(flat) longLongValue], 5000000000,
		"a pin action must carry the pinned message's id through the carrier");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestScreenshotTaken(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *secret = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageScreenshotTaken", @{}), 1001, 4001, NO);
	TGTestExpectTrue(&outcome, [secret isEqualToString:@"Secret wording: screenshot taken"],
		"a screenshot in a secret chat must use the secret-chat wording supplied by the context");

	NSString *other = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageScreenshotTaken", @{}), 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Alice took a screenshot!"],
		"a screenshot taken by another member must name the actor");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageScreenshotTaken", @{}), 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You took a screenshot!"],
		"the current user's screenshot must read in the second person");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatSetTheme(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messageChatSetTheme", @{
		@"theme" : TDFixtureJSON(@"chatThemeEmoji", @{ @"name" : @"Classic"}),
	});
	NSString *other = TGFlattenServiceKindTestText(content, 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Alice changed chat theme to Classic"],
		"an emoji theme set by another member must show the theme's name, not the disabled wording");

	NSString *mine = TGFlattenServiceKindTestText(content, 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You changed chat theme to Classic"],
		"the current user's emoji theme change must read in the second person with the theme's name");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatSetBackground(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messageChatSetBackground", @{
		@"old_background_message_id" : @5000000000,
		@"background" : TDFixtureJSON(@"chatBackground", @{
			@"background" : TDFixtureJSON(@"background", @{ @"id" : @"900"}),
			@"dark_theme_dimming" : @0,
		}),
		@"only_for_self" : @NO,
	});
	NSDictionary *flat = TGFlattenServiceKindTestFlat(content, 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [TGFlattenMessageFixturePresentation(flat).text isEqualToString:@"Alice set a new wallpaper for this chat"],
		"a wallpaper change by another member must name the actor");
	TGTestExpectEqualLongLong(&outcome, [TGMessageBackgroundId(flat) longLongValue], 900,
		"a TDLib background id sent as an int64 string must still reach the carrier as its number");
	TGTestExpectEqualLongLong(&outcome, [TGMessageOldBackgroundId(flat) longLongValue], 5000000000,
		"the replaced wallpaper's message id must reach the carrier as its number");
	TGTestExpectTrue(&outcome, !TGMessageBackgroundOnlyForSelf(flat),
		"a wallpaper set for both sides must not be marked only-for-self");

	NSString *mine = TGFlattenServiceKindTestText(content, 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You set a new wallpaper for this chat"],
		"the current user's wallpaper change must read in the second person");

	NSString *channel = TGFlattenServiceKindTestText(content, 1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel isEqualToString:@"Channel set a new wallpaper"],
		"a channel wallpaper change must read as the channel setting it");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatSetMessageAutoDeleteTime(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *disabled = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatSetMessageAutoDeleteTime", @{
		@"message_auto_delete_time" : @0,
		@"from_user_id" : @1001,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [disabled isEqualToString:@"Alice disabled the auto-delete timer"],
		"a zero auto-delete time must read as the timer being disabled by the named user");

	NSString *set = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatSetMessageAutoDeleteTime", @{
		@"message_auto_delete_time" : @86400,
		@"from_user_id" : @1002,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [set hasPrefix:@"Bob set messages to automatically delete after "],
		"a positive auto-delete time must name the user in from_user_id as the one who set it");

	NSString *channelDisabled = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatSetMessageAutoDeleteTime", @{
		@"message_auto_delete_time" : @0,
		@"from_user_id" : @1001,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channelDisabled isEqualToString:@"Messages in this channel will no longer be automatically deleted"],
		"a channel's auto-delete timer being disabled must read as the channel-wide message");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChatBoost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *single = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatBoost", @{
		@"boost_count" : @1}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [single isEqualToString:@"Alice boosted the group"],
		"a single boost by another member must name the booster");

	NSString *multiple = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatBoost", @{
		@"boost_count" : @3}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [multiple hasPrefix:@"Alice boosted the group "],
		"a multi-boost by another member must name the booster before the boost count");

	NSString *mine = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChatBoost", @{
		@"boost_count" : @1}),
		1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You boosted the group"],
		"the current user's boost must read in the second person");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestVideoChatStarted(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *group = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageVideoChatStarted", @{
		@"group_call_id" : @77,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [group isEqualToString:@"Alice started a voice chat"],
		"a voice chat started in a group must name the actor");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageVideoChatStarted", @{
		@"group_call_id" : @77,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel isEqualToString:@"Live stream started"],
		"a live stream started in a channel must read as a live stream");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestVideoChatEnded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *group = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageVideoChatEnded", @{
		@"duration" : @3725,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [group hasPrefix:@"Alice ended the voice chat ("] && [group hasSuffix:@")"] && ![group containsString:@"()"],
		"a voice chat ended in a group must name the actor and state a non-empty duration");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageVideoChatEnded", @{
		@"duration" : @3725,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel hasPrefix:@"Live stream ended ("] && [channel hasSuffix:@")"] && ![channel containsString:@"()"],
		"a live stream ended in a channel must state a non-empty duration");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestVideoChatScheduled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *group = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageVideoChatScheduled", @{
		@"group_call_id" : @77,
		@"start_date" : @1700003600,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [group hasPrefix:@"Alice scheduled a voice chat for "] && group.length > @"Alice scheduled a voice chat for ".length,
		"a voice chat scheduled in a group must name the actor and the start time");

	NSString *channel = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageVideoChatScheduled", @{
		@"group_call_id" : @77,
		@"start_date" : @1700003600,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [channel hasPrefix:@"Live stream scheduled for "],
		"a live stream scheduled in a channel must read as a scheduled live stream");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestInviteVideoChatParticipants(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *invitesMe = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageInviteVideoChatParticipants", @{
		@"group_call_id" : @77,
		@"user_ids" : @[ @1001 ],
	}),
		1002, 2001, NO);
	TGTestExpectTrue(&outcome, [invitesMe isEqualToString:@"Bob invited you to the voice chat"],
		"an invite that includes the current user must read in the second person");

	NSString *invitesOther = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageInviteVideoChatParticipants", @{
		@"group_call_id" : @77,
		@"user_ids" : @[ @1002 ],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [invitesOther isEqualToString:@"Alice invited Bob to the voice chat"],
		"an invite that does not include the current user must name the invited users");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestContactRegistered(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageContactRegistered", @{}), 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Alice joined Telegram"],
		"a registered contact must read as the contact joining Telegram");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestCustomServiceAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageCustomServiceAction", @{
		@"text" : @"Custom notice",
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Custom notice"],
		"a custom service action must show its own text unchanged");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestGameScore(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messageGameScore", @{
		@"game_message_id" : @5000000090,
		@"game_id" : @"7001",
		@"score" : @42,
	});
	NSString *other = TGFlattenServiceKindTestText(content, 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"Alice scored 42"],
		"a game score by another member must name the player and the score");

	NSString *mine = TGFlattenServiceKindTestText(content, 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"You scored 42"],
		"the current user's game score must read in the second person");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestManagedBotCreated(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageManagedBotCreated", @{
		@"bot_user_id" : @1002,
		@"manager_bot_user_id" : @1001,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Bob was added as a business bot"],
		"a created managed bot must read as the bot's user being added as a business bot");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPaymentSuccessful(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePaymentSuccessful", @{
		@"invoice_chat_id" : @2001,
		@"invoice_message_id" : @5000000091,
		@"currency" : @"USD",
		@"total_amount" : @1500,
		@"subscription_until_date" : @0,
		@"is_recurring" : @NO,
		@"is_first_recurring" : @NO,
		@"invoice_name" : @"Premium",
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text hasPrefix:@"You have just successfully transferred "] && [text hasSuffix:@" to Test Group"],
		"a payment with an invoice chat must name that chat as the recipient");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPaymentSuccessfulBot(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePaymentSuccessfulBot", @{
		@"currency" : @"USD",
		@"total_amount" : @1500,
		@"subscription_until_date" : @0,
		@"is_recurring" : @NO,
		@"is_first_recurring" : @NO,
	}),
		1002, 2001, NO);
	TGTestExpectTrue(&outcome, [text hasPrefix:@"You have just successfully transferred "] && [text hasSuffix:@" to Bob"],
		"a payment made to a bot must name the paying user as the recipient");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPaymentRefunded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePaymentRefunded", @{
		@"owner_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1002}),
		@"currency" : @"USD",
		@"total_amount" : @1500,
		@"invoice_payload" : @"",
		@"telegram_payment_charge_id" : @"charge",
		@"provider_payment_charge_id" : @"provider",
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text hasPrefix:@"Bob refunded you "],
		"a refund must name the owner of the payment identified by owner_id");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPaidMessagesRefunded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePaidMessagesRefunded", @{
		@"message_count" : @3,
		@"star_count" : @50,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text hasPrefix:@"Alice refunded you "] && [text containsString:@"50"],
		"a paid-message refund must name the actor and state the refunded star count");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPaidMessagePriceChanged(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messagePaidMessagePriceChanged", @{
		@"paid_message_star_count" : @25,
	});
	NSString *other = TGFlattenServiceKindTestText(content, 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other hasPrefix:@"Alice changed price to "] && [other hasSuffix:@" per message"] && [other containsString:@"25"],
		"a paid-message price change by another member must name the actor and the new price");

	NSString *mine = TGFlattenServiceKindTestText(content, 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine hasPrefix:@"You changed price to "] && [mine hasSuffix:@" per message"],
		"the current user's paid-message price change must read in the second person");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestDirectMessagePriceChanged(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *disabled = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageDirectMessagePriceChanged", @{
		@"is_enabled" : @NO,
		@"paid_message_star_count" : @0,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [disabled isEqualToString:@"Alice no longer accepts private messages"],
		"a channel turning direct messages off must name the channel's actor");

	NSString *enabledFree = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageDirectMessagePriceChanged", @{
		@"is_enabled" : @YES,
		@"paid_message_star_count" : @0,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [enabledFree isEqualToString:@"Alice now accepts private messages"],
		"a channel turning direct messages on at no price must read as accepting private messages");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestGiveawayCreated(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *stars = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageGiveawayCreated", @{
		@"star_count" : @500,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [stars isEqualToString:@"Alice just started a giveaway of 500 Telegram Stars for its followers."],
		"a channel giveaway of stars must state the star count for its followers");

	NSString *groupStars = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageGiveawayCreated", @{
		@"star_count" : @500,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [groupStars isEqualToString:@"Alice just started a giveaway of 500 Telegram Stars for its members."],
		"a group giveaway of stars must state the star count for its members");

	NSString *premium = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageGiveawayCreated", @{
		@"star_count" : @0,
	}),
		1001, 3001, NO);
	TGTestExpectTrue(&outcome, [premium isEqualToString:@"Alice just started a giveaway of Telegram Premium subscriptions for its followers."],
		"a channel giveaway with no stars must read as a Premium giveaway");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestGiveawayCompleted(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *noWinners = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageGiveawayCompleted", @{
		@"giveaway_message_id" : @5000000092,
		@"winner_count" : @0,
		@"is_star_giveaway" : @NO,
		@"unclaimed_prize_count" : @0,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [noWinners isEqualToString:@"Due to the giveaway terms, no winners could be selected."],
		"a giveaway with zero winners must read as having no winners");

	NSString *allClaimed = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageGiveawayCompleted", @{
		@"giveaway_message_id" : @5000000092,
		@"winner_count" : @3,
		@"is_star_giveaway" : @NO,
		@"unclaimed_prize_count" : @0,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [allClaimed hasSuffix:@" of the giveaway were randomly selected by Telegram."],
		"a giveaway with every prize claimed must read as winners selected by Telegram");

	NSString *partial = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageGiveawayCompleted", @{
		@"giveaway_message_id" : @5000000092,
		@"winner_count" : @3,
		@"is_star_giveaway" : @NO,
		@"unclaimed_prize_count" : @2,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [partial hasSuffix:@", 2 prizes went unclaimed."],
		"a giveaway with unclaimed prizes must state the int32 unclaimed count");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestProximityAlertTriggered(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *near = TDFixtureJSON(@"messageProximityAlertTriggered", @{
		@"traveler_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1002}),
		@"watcher_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"distance" : @250,
	});
	NSString *metres = TGFlattenServiceKindTestText(near, 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [metres isEqualToString:@"Bob is now within 250 m from Alice"],
		"a proximity alert under a kilometre must name both users and state the distance in metres");

	NSString *kilometres = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageProximityAlertTriggered", @{
		@"traveler_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1002}),
		@"watcher_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"distance" : @1500,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [kilometres isEqualToString:@"Bob is now within 1.5 km from Alice"],
		"a proximity alert of a kilometre or more must state the distance in kilometres");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSuggestProfilePhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestProfilePhoto", @{
		@"photo" : TDFixtureJSON(@"chatPhoto", @{
			@"sizes" : @[],
		}),
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Suggested Profile Photo"],
		"a suggested profile photo must read as a suggested profile photo");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSuggestBirthdate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestBirthdate", @{
		@"birthdate" : TDFixtureJSON(@"birthdate", @{ @"day" : @1, @"month" : @2, @"year" : @1990}),
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Suggested Date of Birth"],
		"a suggested birthdate must read as a suggested date of birth");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPassportDataSent(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePassportDataSent", @{
		@"types" : @[ TDFixtureJSON(@"passportElementTypePersonalDetails", @{}) ],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text hasPrefix:@"Test Group received the following documents: "] && text.length > @"Test Group received the following documents: ".length,
		"a passport share must name the recipient chat and list the document kinds sent");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPassportDataReceived(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePassportDataReceived", @{
		@"elements" : @[],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"This message is not supported on your version of Telegram. Please update to the latest version."],
		"a passport data receipt has no service line, so it flattens to the generic unsupported text");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPollOptionAdded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePollOptionAdded", @{
		@"poll_message_id" : @5000000093,
		@"option_id" : @"o1",
		@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Pizza"}),
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Alice added the poll option \"Pizza\""],
		"an added poll option must name the actor and the option's text");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestPollOptionDeleted(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messagePollOptionDeleted", @{
		@"poll_message_id" : @5000000093,
		@"option_id" : @"o1",
		@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Pizza"}),
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Alice removed the poll option \"Pizza\""],
		"a removed poll option must name the actor and the option's text");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChecklistTasksDone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *done = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChecklistTasksDone", @{
		@"checklist_message_id" : @5000000094,
		@"marked_as_done_task_ids" : @[ @1 ],
		@"marked_as_not_done_task_ids" : @[],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [done hasPrefix:@"Alice marked "] && [done hasSuffix:@" as done."],
		"a checklist task marked done must name the actor and state it was marked done");

	NSString *undone = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChecklistTasksDone", @{
		@"checklist_message_id" : @5000000094,
		@"marked_as_done_task_ids" : @[],
		@"marked_as_not_done_task_ids" : @[ @2 ],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [undone hasPrefix:@"Alice marked "] && [undone hasSuffix:@" as undone."],
		"a checklist task marked not done must name the actor and state it was marked undone");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestChecklistTasksAdded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *text = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageChecklistTasksAdded", @{
		@"checklist_message_id" : @5000000094,
		@"tasks" : @[
			TDFixtureJSON(@"checklistTask", @{
				@"id" : @1,
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Buy milk"}),
				@"completion_date" : @0}),
			TDFixtureJSON(@"checklistTask", @{
				@"id" : @2,
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Call Bob"}),
				@"completion_date" : @0}),
		],
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [text hasPrefix:@"Alice added "] && [text hasSuffix:@" to the checklist"] && [text containsString:@"2"],
		"tasks added to a checklist must name the actor and state how many tasks were added");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSuggestedPostApproved(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *content = TDFixtureJSON(@"messageSuggestedPostApproved", @{
		@"suggested_post_message_id" : @5000000095,
		@"price" : TDFixtureJSON(@"suggestedPostPriceStar", @{ @"star_count" : @250}),
		@"send_date" : @1700000000,
	});
	NSString *mine = TGFlattenServiceKindTestText(content, 1001, 2001, YES);
	TGTestExpectTrue(&outcome, [mine isEqualToString:@"Your message was approved"],
		"the current user's approved suggested post must read as the user's message being approved");

	NSString *other = TGFlattenServiceKindTestText(content, 1001, 2001, NO);
	TGTestExpectTrue(&outcome, [other isEqualToString:@"The message was approved"],
		"a suggested post approved by an admin must read as the message being approved");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSuggestedPostDeclined(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *withComment = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostDeclined", @{
		@"suggested_post_message_id" : @5000000095,
		@"comment" : @"Too short",
	}),
		1001, 2001, YES);
	TGTestExpectTrue(&outcome, [withComment isEqualToString:@"Your message was rejected\nToo short"],
		"a declined suggested post with a comment must show the rejection then the comment");

	NSString *bare = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostDeclined", @{
		@"suggested_post_message_id" : @5000000095,
		@"comment" : @"",
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [bare isEqualToString:@"The message was rejected"],
		"a declined suggested post without a comment must show only the rejection");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSuggestedPostApprovalFailed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *gram = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostApprovalFailed", @{
		@"suggested_post_message_id" : @5000000095,
		@"price" : TDFixtureJSON(@"suggestedPostPriceGram", @{ @"gram_cent_count" : @1250}),
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [gram isEqualToString:@"The post wasn't approved because the sender didn't have enough funds to pay 12.50 TON"],
		"a failed approval priced in TON must state the price in TON to the other party");

	NSString *stars = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostApprovalFailed", @{
		@"suggested_post_message_id" : @5000000095,
		@"price" : TDFixtureJSON(@"suggestedPostPriceStar", @{ @"star_count" : @250}),
	}),
		1001, 2001, YES);
	TGTestExpectTrue(&outcome, [stars hasPrefix:@"Your post wasn't approved because you didn't have enough funds to pay "] && [stars containsString:@"250"],
		"a failed approval priced in Stars must state the star count to the current user");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSuggestedPostPaid(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *stars = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostPaid", @{
		@"suggested_post_message_id" : @5000000095,
		@"star_amount" : TDFixtureJSON(@"starAmount", @{ @"star_count" : @300, @"nanostar_count" : @0}),
		@"gram_amount" : @0,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [stars hasPrefix:@"Test Group received "] && [stars hasSuffix:@" for publishing this post"] && [stars containsString:@"300"],
		"a suggested post paid in Stars must name the channel and state the star amount");

	NSString *gram = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostPaid", @{
		@"suggested_post_message_id" : @5000000095,
		@"star_amount" : TDFixtureJSON(@"starAmount", @{ @"star_count" : @0, @"nanostar_count" : @0}),
		@"gram_amount" : @2500000000,
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [gram isEqualToString:@"Test Group received 2.50 TON for publishing this post"],
		"a suggested post paid in TON must state the amount in TON");

	return outcome;
}

TGTestOutcome TGFlattenServiceKindTestSuggestedPostRefunded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *deleted = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostRefunded", @{
		@"suggested_post_message_id" : @5000000095,
		@"reason" : TDFixtureJSON(@"suggestedPostRefundReasonPostDeleted", @{}),
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [deleted isEqualToString:@"Suggested post was refunded because the message was deleted"],
		"a refund because the post was deleted must say so");

	NSString *paymentRefunded = TGFlattenServiceKindTestText(TDFixtureJSON(@"messageSuggestedPostRefunded", @{
		@"suggested_post_message_id" : @5000000095,
		@"reason" : TDFixtureJSON(@"suggestedPostRefundReasonPaymentRefunded", @{}),
	}),
		1001, 2001, NO);
	TGTestExpectTrue(&outcome, [paymentRefunded isEqualToString:@"Suggested post was refunded because the payment for it was refunded"],
		"a refund because the payment was refunded must say so");

	return outcome;
}
