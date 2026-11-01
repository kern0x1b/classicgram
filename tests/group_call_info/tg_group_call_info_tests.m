#import "tg_group_call_info_tests.h"
#import "TDFixtures.h"
#import "../../src/Calls/TGGroupCallInfo.h"
#import "TDGroupCall.h"

static NSDictionary *TGGroupCallInfoTestSpeaker(NSDictionary *participant, BOOL isSpeaking) {
	return TDFixtureJSON(@"groupCallRecentSpeaker", @{
		@"participant_id" : participant,
		@"is_speaking" : @(isSpeaking),
	});
}

static NSDictionary *TGGroupCallInfoTestCall(NSArray *speakers) {
	return TDFixtureJSON(@"groupCall", @{
		@"id" : @7,
		@"unique_id" : @123456,
		@"title" : @"Weekly sync",
		@"invite_link" : @"",
		@"paid_message_star_count" : @0,
		@"scheduled_start_date" : @0,
		@"enabled_start_notification" : @NO,
		@"is_active" : @YES,
		@"is_video_chat" : @NO,
		@"is_live_story" : @NO,
		@"is_rtmp_stream" : @NO,
		@"is_joined" : @NO,
		@"need_rejoin" : @NO,
		@"is_owned" : @NO,
		@"can_be_managed" : @NO,
		@"participant_count" : @3,
		@"has_hidden_listeners" : @NO,
		@"loaded_all_participants" : @YES,
		@"recent_speakers" : speakers,
		@"is_my_video_enabled" : @NO,
		@"is_my_video_paused" : @NO,
		@"can_enable_video" : @NO,
		@"mute_new_participants" : @NO,
		@"can_toggle_mute_new_participants" : @NO,
		@"can_send_messages" : @NO,
		@"are_messages_allowed" : @NO,
		@"can_toggle_are_messages_allowed" : @NO,
		@"can_delete_messages" : @NO,
		@"record_duration" : @0,
		@"is_video_recorded" : @NO,
		@"duration" : @0,
	});
}

static NSDictionary *TGGroupCallInfoTestUserSender(int64_t userId) {
	return TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @(userId)});
}

static NSDictionary *TGGroupCallInfoTestChatSender(int64_t chatId) {
	return TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @(chatId)});
}

static NSArray *TGGroupCallInfoTestTwoSpeakers(void) {
	return @[
		TGGroupCallInfoTestSpeaker(TGGroupCallInfoTestUserSender(42), YES),
		TGGroupCallInfoTestSpeaker(TGGroupCallInfoTestChatSender(-100), NO),
	];
}

TGTestOutcome TGGroupCallInfoTestDecodeReadsEveryField(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDGroupCall *call = [TDGroupCall objectWithJSON:TGGroupCallInfoTestCall(TGGroupCallInfoTestTwoSpeakers())];

	TGTestExpectTrue(&outcome, call != nil,
			"a well-formed groupCall must decode");
	TGTestExpectEqualInteger(&outcome, call.identifier, 7, "id must decode");
	TGTestExpectTrue(&outcome, [call.title isEqualToString:@"Weekly sync"],
			"title must decode");
	TGTestExpectTrue(&outcome, call.isActive,
			"is_active must decode");
	TGTestExpectEqualInteger(&outcome, call.participantCount, 3,
			"participant_count must decode");
	TGTestExpectEqualInteger(&outcome, call.recentSpeakers.count, 2,
			"every recent speaker must decode");

	return outcome;
}

TGTestOutcome TGGroupCallInfoTestDecodeOfAnotherTypeIsRejected(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *wire = [TGGroupCallInfoTestCall(TGGroupCallInfoTestTwoSpeakers()) mutableCopy];
	wire[@"@type"] = @"chat";

	TGTestExpectTrue(&outcome, [TDGroupCall objectWithJSON:wire] == nil,
			"an object of another TDLib type must not decode as a group call");

	return outcome;
}

TGTestOutcome TGGroupCallInfoTestUserAndChatSpeakersKeepTheirOwnIds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDGroupCall *call = [TDGroupCall objectWithJSON:TGGroupCallInfoTestCall(TGGroupCallInfoTestTwoSpeakers())];
	TGGroupCallInfo *info = [TGGroupCallInfo infoForCall:call
		userNameResolver:^NSString *(int64_t userId) {
			if (userId == 42)
				return @"Ann";
			return nil;
		}
		chatTitleResolver:^NSString *(int64_t chatId) {
			if (chatId == -100)
				return @"Team Chat";
			return nil;
		}];

	TGTestExpectTrue(&outcome, [info.title isEqualToString:@"Weekly sync"],
			"the info must carry the call's title");
	TGTestExpectTrue(&outcome, info.isActive,
			"the info must carry whether the call is active");
	TGTestExpectEqualInteger(&outcome, info.participantCount, 3,
			"the info must carry the participant count");
	TGTestExpectEqualInteger(&outcome, info.recentSpeakers.count, 2,
			"the info must keep both speakers in order");

	TGGroupCallSpeaker *user = info.recentSpeakers[0];
	TGTestExpectEqualLongLong(&outcome, user.senderId, 42,
			"a user speaker must keep the user id");
	TGTestExpectTrue(&outcome, !user.isChat,
			"a user speaker must not be marked as a chat");
	TGTestExpectTrue(&outcome, [user.name isEqualToString:@"Ann"],
			"a user speaker must take its name from the user resolver");
	TGTestExpectTrue(&outcome, user.isSpeaking,
			"a user speaker must keep is_speaking");

	TGGroupCallSpeaker *chat = info.recentSpeakers[1];
	TGTestExpectEqualLongLong(&outcome, chat.senderId, -100,
			"a chat speaker must keep the chat id");
	TGTestExpectTrue(&outcome, chat.isChat,
			"a chat speaker must be marked as a chat");
	TGTestExpectTrue(&outcome, [chat.name isEqualToString:@"Team Chat"],
			"a chat speaker must take its name from the chat resolver");
	TGTestExpectTrue(&outcome, !chat.isSpeaking,
			"a chat speaker must keep is_speaking");

	return outcome;
}

TGTestOutcome TGGroupCallInfoTestUnknownNameStaysNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *speakers = @[TGGroupCallInfoTestSpeaker(TGGroupCallInfoTestUserSender(9), NO)];
	TDGroupCall *call = [TDGroupCall objectWithJSON:TGGroupCallInfoTestCall(speakers)];
	TGGroupCallInfo *info = [TGGroupCallInfo infoForCall:call
		userNameResolver:^NSString *(int64_t userId) {
			return nil;
		}
		chatTitleResolver:^NSString *(int64_t chatId) {
			return nil;
		}];

	TGTestExpectEqualInteger(&outcome, info.recentSpeakers.count, 1,
			"a speaker whose name is unknown must still be listed");
	TGTestExpectTrue(&outcome, info.recentSpeakers[0].name == nil,
			"a speaker whose name is unknown must have no name, not an empty one");

	return outcome;
}

TGTestOutcome TGGroupCallInfoTestSpeakerWithoutAParticipantIsDropped(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *speakers = @[
		TDFixtureJSON(@"groupCallRecentSpeaker", @{ @"is_speaking" : @YES}),
		TGGroupCallInfoTestSpeaker(TGGroupCallInfoTestUserSender(42), NO),
	];
	TDGroupCall *call = [TDGroupCall objectWithJSON:TGGroupCallInfoTestCall(speakers)];
	TGGroupCallInfo *info = [TGGroupCallInfo infoForCall:call
		userNameResolver:^NSString *(int64_t userId) {
			return @"Ann";
		}
		chatTitleResolver:^NSString *(int64_t chatId) {
			return nil;
		}];

	TGTestExpectEqualInteger(&outcome, info.recentSpeakers.count, 1,
			"a recent speaker without a participant must be dropped, and the rest kept");
	TGTestExpectEqualLongLong(&outcome, info.recentSpeakers[0].senderId, 42,
			"the kept speaker must be the one with a participant");

	return outcome;
}
