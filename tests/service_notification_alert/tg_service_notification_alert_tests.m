#import "tg_service_notification_alert_tests.h"
#import "TDFixtures.h"
#import "../../src/TDLibClient/TGServiceNotificationAlert.h"
#import "TDLib.h"

static NSDictionary *TGServiceNotificationAlertFor(NSDictionary *json) {
	return TGServiceNotificationAlert([TDUpdateServiceNotification objectWithJSON:json]);
}

TGTestOutcome TGServiceNotificationAlertTestServerNoticesReachTheUser(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *login = TDFixtureJSON(@"updateServiceNotification", @{
		@"type" : @"",
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"New login from an unrecognised device."})}),
	});
	NSDictionary *alert = TGServiceNotificationAlertFor(login);
	TGTestExpectTrue(&outcome,
			[alert[TGServiceNotificationTextKey]
					isEqualToString:@"New login from an unrecognised device."],
			"a service notice from the server carries its text to the alert");
	TGTestExpectTrue(&outcome, ![alert[TGServiceNotificationNeedsLogOutKey] boolValue],
			"an ordinary notice offers no log-out button");

	NSDictionary *keyDrop = TDFixtureJSON(@"updateServiceNotification", @{
		@"type" : @"AUTH_KEY_DROP_DUPLICATE",
		@"content" : TDFixtureJSON(@"messageText", @{ @"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"  Session revoked.  "})}),
	});
	NSDictionary *dropAlert = TGServiceNotificationAlertFor(keyDrop);
	TGTestExpectTrue(&outcome,
			[dropAlert[TGServiceNotificationTextKey] isEqualToString:@"Session revoked."],
			"surrounding whitespace is not part of the message");
	TGTestExpectTrue(&outcome, [dropAlert[TGServiceNotificationNeedsLogOutKey] boolValue],
			"an AUTH_KEY_DROP notice is the one that offers to log out");

	NSDictionary *photo = TDFixtureJSON(@"updateServiceNotification", @{
		@"type" : @"",
		@"content" : TDFixtureJSON(@"messagePhoto", @{ @"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"Look at this"})}),
	});
	TGTestExpectTrue(&outcome,
		[TGServiceNotificationAlertFor(photo)[TGServiceNotificationTextKey]
			isEqualToString:@"Look at this"],
		"a notice sent as a captioned photo still reads as its caption");

	TGTestExpectTrue(&outcome,
		TGServiceNotificationAlertFor(TDFixtureJSON(@"updateServiceNotification", @{
			@"type" : @"",
			@"content" : TDFixtureJSON(@"messageText", @{ @"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"   "})})})) == nil,
		"a notice with nothing to say raises no alert");
	TGTestExpectTrue(&outcome, TGServiceNotificationAlert(nil) == nil,
			"no update at all raises no alert");
	TGTestExpectTrue(&outcome,
		TGServiceNotificationAlertFor(TDFixtureJSON(@"updateServiceNotification", @{
			@"type" : @"",
			@"content" : TDFixtureJSON(@"messageContactRegistered", @{})})) == nil,
		"a content kind with no text of its own raises no alert either");

	return outcome;
}
