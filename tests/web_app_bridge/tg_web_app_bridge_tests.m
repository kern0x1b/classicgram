#import "tg_web_app_bridge_tests.h"
#import "../../src/Utilities/TGWebAppBridge.h"

static NSDictionary *TGWebAppBridgeTestEvent(NSString *urlString) {
	return [TGWebAppBridge eventFromURL:[NSURL URLWithString:urlString]];
}

static NSDictionary *TGWebAppBridgeTestEventOf(NSString *type, NSDictionary *data) {
	return @{@"type" : type, @"data" : data ?: @{}};
}

static TGWebAppBridgeAction TGWebAppBridgeTestActionOf(NSString *type, NSDictionary *data) {
	return [TGWebAppBridge actionForEvent:TGWebAppBridgeTestEventOf(type, data)];
}

static NSURL *TGWebAppBridgeTestLinkOf(NSString *type, id link) {
	return [TGWebAppBridge linkURLForEvent:TGWebAppBridgeTestEventOf(type, link ? @{@"url" : link} : nil)];
}

static NSString *TGWebAppBridgeTestScriptScheme(void) {
	return [NSString stringWithFormat:@"%@://event?type=", [TGWebAppBridge eventScheme]];
}

TGTestOutcome TGWebAppBridgeTestWhichEventsAreRead(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *close = TGWebAppBridgeTestEvent(@"tgwebappevent://event?type=web_app_close&data=%7B%7D");
	TGTestExpectTrue(&outcome, [close[@"type"] isEqualToString:@"web_app_close"],
		"an event names its type in the type field");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[close[@"data"] count], 0,
		"an empty JSON object is the payload of an event that carries none");

	NSDictionary *link = TGWebAppBridgeTestEvent(
		@"tgwebappevent://event?type=web_app_open_link&data=%7B%22url%22%3A%22https%3A%2F%2Fexample.com%2Fa%22%7D");
	TGTestExpectTrue(&outcome, [link[@"data"][@"url"] isEqualToString:@"https://example.com/a"],
		"the JSON payload is decoded from its percent-encoded form");

	TGTestExpectTrue(&outcome, TGWebAppBridgeTestEvent(@"https://example.com/?type=web_app_close") == nil,
		"a page address with a type in its query is not an event");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestEvent(@"tgwebappevent://event?data=%7B%7D") == nil,
		"an event without a type is not read");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestEvent(@"tgwebappevent://event?type=") == nil,
		"an event with an empty type is not read");

	NSDictionary *broken = TGWebAppBridgeTestEvent(@"tgwebappevent://event?type=web_app_close&data=%7B");
	TGTestExpectEqualInteger(&outcome, (NSInteger)[broken[@"data"] count], 0,
		"a payload that is not a JSON object is read as an empty one, never as a partial object");

	return outcome;
}

TGTestOutcome TGWebAppBridgeTestWhatEachEventDoes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestActionOf(@"web_app_close", nil),
		TGWebAppBridgeActionClose, "closing the page closes the web app");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestActionOf(@"web_app_open_link", @{@"url" : @"https://example.com"}),
		TGWebAppBridgeActionOpenLink, "a link to a web page is opened outside the web app");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestActionOf(@"web_app_setup_main_button", nil),
		TGWebAppBridgeActionUnsupported, "an event the client does not handle is declared unsupported");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestActionOf(@"web_app_data_send", nil),
		TGWebAppBridgeActionUnsupported, "sending data to the bot is unsupported, so the page gets no reply");
	TGTestExpectEqualInteger(&outcome, [TGWebAppBridge actionForEvent:nil], TGWebAppBridgeActionUnsupported,
		"no event at all is unsupported");

	return outcome;
}

TGTestOutcome TGWebAppBridgeTestWhichLinksOpen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGWebAppBridgeTestLinkOf(@"web_app_open_link", @"HTTPS://example.com/x") absoluteString].length > 0,
		"an upper-case https scheme is still a web link");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_open_link", @"javascript:alert(1)") == nil,
		"a javascript link is never opened");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_open_link", @"tg://resolve?domain=x") == nil,
		"a link that is not a web address is not opened from a web app");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_open_link", nil) == nil,
		"an open-link event without a url opens nothing");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_open_link", @42) == nil,
		"a url that is not text opens nothing");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_close", @"https://example.com") == nil,
		"only the open-link event carries a link");
	TGTestExpectTrue(&outcome, [TGWebAppBridge mayLoadURL:[NSURL URLWithString:@"https://example.com/page"]],
		"a page on a web address may load inside the web app");
	TGTestExpectTrue(&outcome, [TGWebAppBridge mayLoadURL:[NSURL URLWithString:@"HTTP://example.com"]],
		"the scheme is compared without regard to case");
	TGTestExpectTrue(&outcome, ![TGWebAppBridge mayLoadURL:[NSURL URLWithString:@"tg://resolve?domain=x"]],
		"a page cannot hand a Telegram link to the system");
	TGTestExpectTrue(&outcome, ![TGWebAppBridge mayLoadURL:[NSURL URLWithString:@"mailto:someone@example.com"]],
		"a page cannot open another app through its scheme");
	TGTestExpectTrue(&outcome, ![TGWebAppBridge mayLoadURL:[NSURL URLWithString:@"javascript:alert(1)"]],
		"a page cannot run script in a navigation");

	return outcome;
}

TGTestOutcome TGWebAppBridgeTestWhatThePageSeesOfTheHost(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *script = [TGWebAppBridge injectedScript];
	TGTestExpectTrue(&outcome, [script rangeOfString:@"window.TelegramWebviewProxy"].location != NSNotFound,
		"the page finds the proxy under the name the web app SDK checks");
	TGTestExpectTrue(&outcome, [script rangeOfString:@"postEvent: function (eventType, eventData)"].location != NSNotFound,
		"the proxy takes the event type and the JSON payload the SDK passes");
	TGTestExpectTrue(&outcome, [script rangeOfString:TGWebAppBridgeTestScriptScheme()].location != NSNotFound,
		"the proxy reports through the scheme the bridge reads");
	TGTestExpectTrue(&outcome, [script rangeOfString:@"%"].location == NSNotFound,
		"the script has no format placeholder left in it");

	return outcome;
}
