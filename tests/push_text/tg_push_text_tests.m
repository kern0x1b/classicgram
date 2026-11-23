#import "tg_push_text_tests.h"
#import "TDFixtures.h"
#import "TDNotification.h"
#import "TDPushMessageContent.h"
#import "../../src/TDLibClient/TGNotificationPushText.h"
#import "../../src/Wire/Flatten/TGServiceLine.h"
#import "TGStrings.h"

static TDPushMessageContent *TGPushContent(NSString *type, NSDictionary *fields) {
	NSMutableDictionary *content = [NSMutableDictionary dictionaryWithDictionary:fields];
	content[@"@type"] = type;
	return [TDPushMessageContent objectWithJSON:content];
}

static NSString *TGPushLine(NSString *type, NSDictionary *fields) {
	return TGPushNotificationText(TGPushContent(type, fields), @"Marianna");
}

TGTestOutcome TGPushTextTestKindsThatReadAsANewMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentStory", @{}) isEqualToString:
					@"Marianna shared a story with you"],
			"a story notification says a story was shared, not that there is a new message");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentStory", @{@"is_mention" : @YES}) isEqualToString:
					@"Marianna mentioned you in a story"],
			"being mentioned in a story is a different line from being shown one");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentChatSetTheme", @{@"name" : @"Emerald"}) isEqualToString:
					@"Marianna changed chat theme to Emerald"],
			"a theme change names the theme");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentChatSetTheme", @{@"name" : @""}) isEqualToString:
					@"Marianna disabled chat theme"],
			"an empty theme name is a theme being turned off");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentChatSetBackground", @{@"is_same" : @YES})
					isEqualToString:@"Marianna set the same wallpaper for this chat"],
			"the same wallpaper and a new one read differently");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentChatSetBackground", @{}) isEqualToString:
					@"Marianna set a new wallpaper for this chat"],
			"a new wallpaper reads as a new one");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentRecurringPayment", @{@"amount" : @"$5.00"})
					isEqualToString:@"You were charged $5.00"],
			"a recurring payment names the amount charged");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentProximityAlertTriggered", @{@"distance" : @1500})
					isEqualToString:@"Marianna is now within 1.5 km from you"],
			"a proximity alert reads in kilometres past a thousand metres");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentProximityAlertTriggered", @{@"distance" : @300})
					isEqualToString:@"Marianna is now within 300 m from you"],
			"and in metres below that");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentChecklistTasksAdded", @{@"task_count" : @3})
					isEqualToString:@"Marianna added 3 tasks to the checklist"],
			"added checklist tasks are counted");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentChecklistTasksDone", @{@"task_count" : @1})
					isEqualToString:@"Marianna marked 1 task as done."],
			"one finished task is singular");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentPollOptionAdded", @{@"text" : @"Tuesday"})
					isEqualToString:@"Marianna added the poll option \"Tuesday\""],
			"a new poll option is quoted");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentSuggestProfilePhoto", @{}) isEqualToString:
					@"Suggested Profile Photo"],
			"a suggested photo reads as the chat's own service line does");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentSuggestBirthdate", @{}) isEqualToString:
					@"Suggested Date of Birth"],
			"and so does a suggested birthdate");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentUpgradedGift", @{@"is_upgrade" : @YES})
					isEqualToString:@"Marianna turned a gift into a unique collectible"],
			"an upgraded gift says what happened to it");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentGift", @{@"star_count" : @0}) isEqualToString:
					@"Marianna sent you a gift"],
			"a gift with no stars behind it is simply a gift");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentInviteVideoChatParticipants",
					@{@"is_current_user" : @YES}) isEqualToString:
					@"Marianna invited you to a video chat"],
			"being invited to a video chat is not the same as others being invited");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentHidden", @{}) isEqualToString:
					@"You have a new message"],
			"a hidden push is the one kind that really is just a new message");

	TGTestExpectTrue(&outcome,
			[TGPushNotificationText(nil, @"M") isEqualToString:TGStr_PUSH_LOCKED_MESSAGE(@"")],
			"no content at all reads as the locked line");

	TGTestExpectTrue(&outcome,
			TGPushNotificationIsSelfNarrating(TGPushContent(@"pushMessageContentRecurringPayment", @{})),
			"a line that does not name its actor must not be prefixed with the sender's name");
	TGTestExpectTrue(&outcome,
			!TGPushNotificationIsSelfNarrating(TGPushContent(@"pushMessageContentSuggestBirthdate", @{})),
			"a bare noun phrase still wants the sender's name in front of it");

	return outcome;
}

TGTestOutcome TGPushTextTestPinnedTextQuotesTheText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentText", @{@"text" : @"Hi", @"is_pinned" : @YES}) isEqualToString:
					TGComposePinnedNotice(@"Marianna", @"\"Hi\"")],
			"a pinned text message quotes its text in the pinned notice");
	TGTestExpectTrue(&outcome,
			[TGPushLine(@"pushMessageContentText", @{@"text" : @"Hi"}) isEqualToString:@"Hi"],
			"a text push that is not pinned is its own text");
	TGTestExpectTrue(&outcome,
			TGPushNotificationIsSelfNarrating(TGPushContent(@"pushMessageContentText", @{@"is_pinned" : @YES})),
			"a pinned notice names the actor itself, so the sender is not prefixed again");

	return outcome;
}

TGTestOutcome TGPushTextTestForumTopicIdFromNotification(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDNotification *notification = [TDNotification objectWithJSON:TDFixtureJSON(@"notification", @{
		@"type" : TDFixtureJSON(@"notificationTypeNewMessage", @{
			@"message" : TDFixtureJSON(@"message", @{
				@"topic_id" : TDFixtureJSON(@"messageTopicForum", @{
					@"forum_topic_id" : @42,
				}),
			}),
		}),
	})];

	TGTestExpectEqualInteger(&outcome, TGNotificationForumTopicId(notification), 42,
			"a notification for a forum message must yield its forum_topic_id");

	return outcome;
}

TGTestOutcome TGPushTextTestForumTopicIdIsZeroForOtherTopicsAndNotifications(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDNotification *thread = [TDNotification objectWithJSON:TDFixtureJSON(@"notification", @{
		@"type" : TDFixtureJSON(@"notificationTypeNewMessage", @{
			@"message" : TDFixtureJSON(@"message", @{
				@"topic_id" : TDFixtureJSON(@"messageTopicThread", @{ @"message_thread_id" : @42}),
			}),
		}),
	})];
	TGTestExpectEqualInteger(&outcome, TGNotificationForumTopicId(thread), 0,
			"a non-forum message topic must not be reported as a forum topic id");

	TDNotification *timeout = [TDNotification objectWithJSON:TDFixtureJSON(@"notification", @{
		@"type" : @{@"@type" : @"notificationTypeMessageTimeout"},
	})];
	TGTestExpectEqualInteger(&outcome, TGNotificationForumTopicId(timeout), 0,
			"a non-new-message notification type must yield 0");
	TGTestExpectEqualInteger(&outcome, TGNotificationForumTopicId(nil), 0,
			"a nil notification must yield 0, not crash");

	return outcome;
}
