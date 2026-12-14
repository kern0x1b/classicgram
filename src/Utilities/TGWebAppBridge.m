#import "TGWebAppBridge.h"
#import <ctype.h>

static NSString *TGWebAppStringValue(NSDictionary *payload, NSString *key) {
	id value = payload[key];
	return [value isKindOfClass:NSString.class] && [value length] ? value : nil;
}

static BOOL TGWebAppBoolValue(NSDictionary *payload, NSString *key, BOOL *flag) {
	id value = payload[key];
	if (!value || CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID())
		return NO;
	*flag = [value boolValue];
	return YES;
}

static BOOL TGWebAppOptionalBoolValue(NSDictionary *payload, NSString *key, BOOL *flag) {
	return payload[key] ? TGWebAppBoolValue(payload, key, flag) : YES;
}

static BOOL TGWebAppColourFromHex(NSString *text, NSNumber **colour) {
	if (text.length != 7 || [text characterAtIndex:0] != '#')
		return NO;
	unsigned int value = 0;
	for (NSUInteger index = 1; index < 7; index++) {
		unichar digit = [text characterAtIndex:index];
		if (digit > 0x7f || !isxdigit((int)digit))
			return NO;
		unsigned int nibble = isdigit((int)digit) ? (unsigned int)(digit - '0') : (unsigned int)(tolower((int)digit) - 'a' + 10);
		value = value * 16 + nibble;
	}
	*colour = @(value);
	return YES;
}

static BOOL TGWebAppOptionalColourValue(NSDictionary *payload, NSString *key, NSNumber **colour) {
	id text = payload[key];
	if (!text)
		return YES;
	return [text isKindOfClass:NSString.class] && TGWebAppColourFromHex(text, colour);
}

static NSURL *TGWebAppWebLinkValue(NSDictionary *payload) {
	NSString *text = TGWebAppStringValue(payload, @"url");
	NSURL *url = text ? [NSURL URLWithString:text] : nil;
	return url && [TGWebAppBridge mayLoadURL:url] ? url : nil;
}

static NSURL *TGWebAppTelegramLinkValue(NSDictionary *payload) {
	NSString *path = TGWebAppStringValue(payload, @"path_full");
	if (![path hasPrefix:@"/"])
		return nil;
	return [NSURL URLWithString:[@"https://t.me" stringByAppendingString:path]];
}

static TGWebAppEventKind TGWebAppEventKindNamed(NSString *name) {
	static NSDictionary *kinds = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		kinds = @{
			@"web_app_ready" : @(TGWebAppEventKindReady),
			@"web_app_expand" : @(TGWebAppEventKindExpand),
			@"web_app_close" : @(TGWebAppEventKindClose),
			@"web_app_open_link" : @(TGWebAppEventKindOpenLink),
			@"web_app_open_tg_link" : @(TGWebAppEventKindOpenTgLink),
			@"web_app_setup_main_button" : @(TGWebAppEventKindSetupMainButton),
			@"web_app_setup_back_button" : @(TGWebAppEventKindSetupBackButton),
			@"web_app_request_theme" : @(TGWebAppEventKindRequestTheme),
			@"web_app_request_viewport" : @(TGWebAppEventKindRequestViewport),
			@"web_app_set_header_color" : @(TGWebAppEventKindCosmetic),
			@"web_app_set_background_color" : @(TGWebAppEventKindCosmetic),
			@"web_app_data_send" : @(TGWebAppEventKindUnsupported)
		};
	});
	NSNumber *kind = kinds[name];
	return kind ? kind.integerValue : TGWebAppEventKindUnsupported;
}

@interface TGWebAppMainButton ()
+ (TGWebAppMainButton *)buttonFromPayload:(NSDictionary *)payload;
@end

@implementation TGWebAppMainButton {
	BOOL _visible;
	BOOL _active;
	BOOL _progress;
	NSString *_text;
	NSNumber *_colour;
	NSNumber *_textColour;
}

+ (TGWebAppMainButton *)buttonFromPayload:(NSDictionary *)payload {
	BOOL visible = NO;
	BOOL active = YES;
	BOOL progress = NO;
	if (!TGWebAppBoolValue(payload, @"is_visible", &visible) ||
		!TGWebAppOptionalBoolValue(payload, @"is_active", &active) ||
		!TGWebAppOptionalBoolValue(payload, @"is_progress_visible", &progress))
		return nil;
	NSString *text = TGWebAppStringValue(payload, @"text");
	if (visible && !text)
		return nil;
	NSNumber *colour = nil;
	NSNumber *textColour = nil;
	if (!TGWebAppOptionalColourValue(payload, @"color", &colour) ||
		!TGWebAppOptionalColourValue(payload, @"text_color", &textColour))
		return nil;
	TGWebAppMainButton *button = [[TGWebAppMainButton alloc] init];
	button->_visible = visible;
	button->_active = active;
	button->_progress = progress;
	button->_text = text;
	button->_colour = colour;
	button->_textColour = textColour;
	return button;
}

@end

@implementation TGWebAppEvent {
	NSString *_name;
	TGWebAppEventKind _kind;
	NSURL *_link;
	NSURL *_telegramLink;
	TGWebAppMainButton *_mainButton;
	BOOL _backButtonVisible;
}

+ (TGWebAppEvent *)eventNamed:(NSString *)name payload:(NSDictionary *)payload {
	TGWebAppEvent *event = [[TGWebAppEvent alloc] init];
	event->_name = [name copy];
	event->_kind = TGWebAppEventKindNamed(name);
	BOOL accepted = YES;
	switch (event->_kind) {
		case TGWebAppEventKindOpenLink:
			event->_link = TGWebAppWebLinkValue(payload);
			accepted = event->_link != nil;
			break;
		case TGWebAppEventKindOpenTgLink:
			event->_telegramLink = TGWebAppTelegramLinkValue(payload);
			accepted = event->_telegramLink != nil;
			break;
		case TGWebAppEventKindSetupMainButton:
			event->_mainButton = [TGWebAppMainButton buttonFromPayload:payload];
			accepted = event->_mainButton != nil;
			break;
		case TGWebAppEventKindSetupBackButton:
			accepted = TGWebAppBoolValue(payload, @"is_visible", &event->_backButtonVisible);
			break;
		case TGWebAppEventKindUnsupported:
		case TGWebAppEventKindReady:
		case TGWebAppEventKindExpand:
		case TGWebAppEventKindClose:
		case TGWebAppEventKindRequestTheme:
		case TGWebAppEventKindRequestViewport:
		case TGWebAppEventKindCosmetic:
			break;
	}
	if (!accepted)
		event->_kind = TGWebAppEventKindUnsupported;
	return event;
}

@end

@implementation TGWebAppBridge

+ (NSString *)eventScheme {
	return @"tgwebappevent";
}

+ (NSString *)injectedScript {
	return [NSString stringWithFormat:
		@"window.TelegramWebviewProxy = {postEvent: function (eventType, eventData) {"
		"var frame = document.createElement('iframe');"
		"frame.style.display = 'none';"
		"frame.src = '%@://event?type=' + encodeURIComponent(eventType) + '&data=' + encodeURIComponent(eventData || '{}');"
		"document.body.appendChild(frame);"
		"setTimeout(function () { document.body.removeChild(frame); }, 1000);"
		"}};", [self eventScheme]];
}

+ (TGWebAppEvent *)eventFromURL:(NSURL *)url {
	if ([url.scheme caseInsensitiveCompare:[self eventScheme]] != NSOrderedSame)
		return nil;

	NSString *type = nil;
	NSString *data = nil;
	for (NSString *pair in [url.query componentsSeparatedByString:@"&"]) {
		NSRange equals = [pair rangeOfString:@"="];
		if (equals.location == NSNotFound)
			continue;
		NSString *name = [pair substringToIndex:equals.location];
		NSString *value = [[pair substringFromIndex:equals.location + 1]
			stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
		if ([name isEqualToString:@"type"])
			type = value;
		else if ([name isEqualToString:@"data"])
			data = value;
	}
	if (!type.length)
		return nil;

	id payload = nil;
	if (data.length)
		payload = [NSJSONSerialization JSONObjectWithData:[data dataUsingEncoding:NSUTF8StringEncoding]
												  options:0
													error:nil];
	return [TGWebAppEvent eventNamed:type payload:[payload isKindOfClass:NSDictionary.class] ? payload : @{}];
}

+ (BOOL)mayLoadURL:(NSURL *)url {
	NSString *scheme = url.scheme.lowercaseString;
	return [scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"];
}

+ (NSString *)receiveScriptForEvent:(NSString *)name payload:(NSDictionary *)payload {
	NSData *json = [NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
	return [NSString stringWithFormat:@"window.Telegram.WebView.receiveEvent('%@',%@);",
		name, [[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding]];
}

+ (NSString *)viewportChangedScriptForHeight:(double)height {
	return [self receiveScriptForEvent:@"viewport_changed" payload:@{
		@"height" : @(height),
		@"is_state_stable" : @YES,
		@"is_expanded" : @YES
	}];
}

+ (NSString *)themeChangedScriptForColours:(NSDictionary *)colours {
	NSMutableDictionary *params = [NSMutableDictionary dictionaryWithCapacity:colours.count];
	for (NSString *key in colours)
		params[key] = [NSString stringWithFormat:@"#%06x", [colours[key] unsignedIntValue]];
	return [self receiveScriptForEvent:@"theme_changed" payload:@{@"theme_params" : params}];
}

@end
