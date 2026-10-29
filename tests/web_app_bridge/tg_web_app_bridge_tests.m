#import "tg_web_app_bridge_tests.h"
#import "../../src/Utilities/TGWebAppBridge.h"

static TGWebAppEvent *TGWebAppBridgeTestEvent(NSString *urlString) {
	return [TGWebAppBridge eventFromURL:[NSURL URLWithString:urlString]];
}

static TGWebAppEvent *TGWebAppBridgeTestEventOf(NSString *type, NSDictionary *data) {
	return [TGWebAppEvent eventNamed:type payload:data ?: @{}];
}

static TGWebAppEventKind TGWebAppBridgeTestKindOf(NSString *type, NSDictionary *data) {
	return TGWebAppBridgeTestEventOf(type, data).kind;
}

static NSURL *TGWebAppBridgeTestLinkOf(NSString *type, id link) {
	return TGWebAppBridgeTestEventOf(type, link ? @{@"url" : link} : nil).link;
}

static NSString *TGWebAppBridgeTestScriptScheme(void) {
	return [NSString stringWithFormat:@"%@://event?type=", [TGWebAppBridge eventScheme]];
}

static BOOL TGWebAppBridgeTestContains(NSString *text, NSString *fragment) {
	return [text rangeOfString:fragment].location != NSNotFound;
}

TGTestOutcome TGWebAppBridgeTestWhichEventsAreRead(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGWebAppEvent *close = TGWebAppBridgeTestEvent(@"tgwebappevent://event?type=web_app_close&data=%7B%7D");
	TGTestExpectTrue(&outcome, [close.name isEqualToString:@"web_app_close"],
		"an event names its type in the type field");
	TGTestExpectEqualInteger(&outcome, close.kind, TGWebAppEventKindClose,
		"the type field decides which event it is");

	TGWebAppEvent *link = TGWebAppBridgeTestEvent(
		@"tgwebappevent://event?type=web_app_open_link&data=%7B%22url%22%3A%22https%3A%2F%2Fexample.com%2Fa%22%7D");
	TGTestExpectTrue(&outcome, [link.link.absoluteString isEqualToString:@"https://example.com/a"],
		"the JSON payload is decoded from its percent-encoded form");

	TGTestExpectTrue(&outcome, TGWebAppBridgeTestEvent(@"https://example.com/?type=web_app_close") == nil,
		"a page address with a type in its query is not an event");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestEvent(@"tgwebappevent://event?data=%7B%7D") == nil,
		"an event without a type is not read");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestEvent(@"tgwebappevent://event?type=") == nil,
		"an event with an empty type is not read");

	TGWebAppEvent *broken = TGWebAppBridgeTestEvent(@"tgwebappevent://event?type=web_app_close&data=%7B");
	TGTestExpectEqualInteger(&outcome, broken.kind, TGWebAppEventKindClose,
		"a payload that is not a JSON object is read as an empty one, never as a partial object");

	return outcome;
}

TGTestOutcome TGWebAppBridgeTestWhatEachEventDoes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_ready", nil), TGWebAppEventKindReady,
		"the page reports that it has loaded, which ends the loading indicator");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_expand", nil), TGWebAppEventKindExpand,
		"expanding is answered with the viewport, which is always full height");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_close", nil), TGWebAppEventKindClose,
		"closing the page closes the web app");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_request_theme", nil), TGWebAppEventKindRequestTheme,
		"the page asks for the theme parameters");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_request_viewport", nil), TGWebAppEventKindRequestViewport,
		"the page asks for the viewport");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_set_header_color", @{@"color" : @"#112233"}),
		TGWebAppEventKindCosmetic, "a header colour is accepted and not drawn, because the header keeps the client's theme");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_set_background_color", @{@"color" : @"#112233"}),
		TGWebAppEventKindCosmetic, "a background colour is accepted and not drawn, because the page keeps the client's theme");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_data_send", @{@"data" : @"x"}),
		TGWebAppEventKindUnsupported, "sending data to the bot is unsupported, so the page gets no reply");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_some_future_event", nil),
		TGWebAppEventKindUnsupported, "an event the client does not know is declared unsupported");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"", nil), TGWebAppEventKindUnsupported,
		"an event with no name is declared unsupported");

	return outcome;
}

TGTestOutcome TGWebAppBridgeTestWhichLinksOpen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGWebAppBridgeTestLinkOf(@"web_app_open_link", @"HTTPS://example.com/x") absoluteString].length > 0,
		"an upper-case https scheme is still a web link");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_open_link", @"javascript:alert(1)") == nil,
		"a javascript link is never opened");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_open_link", @{@"url" : @"javascript:alert(1)"}),
		TGWebAppEventKindUnsupported, "a link that may not open is declared unsupported, not opened");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_open_link", @"tg://resolve?domain=x") == nil,
		"a link that is not a web address is not opened from a web app");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestLinkOf(@"web_app_open_link", nil) == nil,
		"an open-link event without a url opens nothing");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_open_link", nil), TGWebAppEventKindUnsupported,
		"an open-link event without a url is declared unsupported");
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

TGTestOutcome TGWebAppBridgeTestWhereATelegramLinkGoes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGWebAppEvent *event = TGWebAppBridgeTestEventOf(@"web_app_open_tg_link", @{@"path_full" : @"/durov?startapp=x"});
	TGTestExpectEqualInteger(&outcome, event.kind, TGWebAppEventKindOpenTgLink,
		"a Telegram link is routed through the client's own link handler");
	TGTestExpectTrue(&outcome, [event.telegramLink.absoluteString isEqualToString:@"https://t.me/durov?startapp=x"],
		"the path is joined to the Telegram web address, never to another scheme");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_open_tg_link", @{@"path_full" : @"durov"}),
		TGWebAppEventKindUnsupported, "a path without a leading slash is declared unsupported");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_open_tg_link", nil),
		TGWebAppEventKindUnsupported, "a Telegram link without a path is declared unsupported");

	return outcome;
}

TGTestOutcome TGWebAppBridgeTestWhatTheMainAndBackButtonsCarry(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGWebAppEvent *main = TGWebAppBridgeTestEventOf(@"web_app_setup_main_button", @{
		@"is_visible" : @YES,
		@"is_active" : @NO,
		@"is_progress_visible" : @YES,
		@"text" : @"Pay",
		@"color" : @"#336699",
		@"text_color" : @"#ffffff"});
	TGTestExpectEqualInteger(&outcome, main.kind, TGWebAppEventKindSetupMainButton,
		"a complete main button setup is accepted");
	TGTestExpectTrue(&outcome, main.mainButton.visible && !main.mainButton.active && main.mainButton.progress,
		"visibility, activity and progress are read as sent");
	TGTestExpectTrue(&outcome, [main.mainButton.text isEqualToString:@"Pay"], "the button text is read as sent");
	TGTestExpectEqualInteger(&outcome, [main.mainButton.colour unsignedIntValue], 0x336699,
		"the background colour is read from its #rrggbb form");
	TGTestExpectEqualInteger(&outcome, [main.mainButton.textColour unsignedIntValue], 0xffffff,
		"the text colour is read from its #rrggbb form");

	TGWebAppEvent *plain = TGWebAppBridgeTestEventOf(@"web_app_setup_main_button", @{@"is_visible" : @YES, @"text" : @"Next"});
	TGTestExpectTrue(&outcome, plain.mainButton.active && !plain.mainButton.progress,
		"a button the page does not mark inactive is active, and it shows no progress");
	TGTestExpectTrue(&outcome, plain.mainButton.colour == nil && plain.mainButton.textColour == nil,
		"a button without colours takes the theme's own colours");

	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_setup_main_button", @{@"is_visible" : @NO}),
		TGWebAppEventKindSetupMainButton, "a hidden button needs no text");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_setup_main_button", @{@"is_visible" : @YES}),
		TGWebAppEventKindUnsupported, "a visible button without text is declared unsupported");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_setup_main_button",
		@{@"is_visible" : @YES, @"text" : @"Pay", @"color" : @"blue"}),
		TGWebAppEventKindUnsupported, "a colour that is not #rrggbb is declared unsupported, never guessed");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_setup_main_button", @{@"text" : @"Pay"}),
		TGWebAppEventKindUnsupported, "a button setup without a visibility flag is declared unsupported");

	TGWebAppEvent *back = TGWebAppBridgeTestEventOf(@"web_app_setup_back_button", @{@"is_visible" : @YES});
	TGTestExpectEqualInteger(&outcome, back.kind, TGWebAppEventKindSetupBackButton, "a back button setup is accepted");
	TGTestExpectTrue(&outcome, back.backButtonVisible, "the back button is shown when the page asks for it");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_setup_back_button", @{@"is_visible" : @1}),
		TGWebAppEventKindUnsupported, "a visibility flag that is a number and not a boolean is declared unsupported");
	TGTestExpectEqualInteger(&outcome, TGWebAppBridgeTestKindOf(@"web_app_setup_back_button", @{@"is_visible" : @"yes"}),
		TGWebAppEventKindUnsupported, "a visibility flag that is text is declared unsupported");

	return outcome;
}

TGTestOutcome TGWebAppBridgeTestWhatRepliesThePageGets(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *viewport = [TGWebAppBridge viewportChangedScriptForHeight:412];
	TGTestExpectTrue(&outcome, [viewport hasPrefix:@"window.Telegram.WebView.receiveEvent('viewport_changed',"],
		"a viewport reply goes to the SDK's receiveEvent under its event name");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestContains(viewport, @"\"height\":412"),
		"the viewport reply carries the height in points");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestContains(viewport, @"\"is_expanded\":true")
		&& TGWebAppBridgeTestContains(viewport, @"\"is_state_stable\":true"),
		"the viewport reply is expanded and stable, because the page is always full height");

	NSString *theme = [TGWebAppBridge themeChangedScriptForColours:@{@"bg_color" : @0x112233, @"text_color" : @0xffffff}];
	TGTestExpectTrue(&outcome, [theme hasPrefix:@"window.Telegram.WebView.receiveEvent('theme_changed',"],
		"a theme reply goes to the SDK's receiveEvent under its event name");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestContains(theme, @"\"theme_params\":{"),
		"the theme reply nests its colours under theme_params");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestContains(theme, @"\"bg_color\":\"#112233\""),
		"a colour reaches the page as #rrggbb under its Telegram name");
	TGTestExpectTrue(&outcome, TGWebAppBridgeTestContains(theme, @"\"text_color\":\"#ffffff\""),
		"every colour in the set reaches the page");

	NSString *pressed = [TGWebAppBridge receiveScriptForEvent:@"main_button_pressed" payload:@{}];
	TGTestExpectTrue(&outcome, [pressed isEqualToString:@"window.Telegram.WebView.receiveEvent('main_button_pressed',{});"],
		"a press with no payload is delivered with an empty object");

	return outcome;
}
