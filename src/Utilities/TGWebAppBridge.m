#import "TGWebAppBridge.h"

static NSString *const TGWebAppBridgeCloseType = @"web_app_close";
static NSString *const TGWebAppBridgeOpenLinkType = @"web_app_open_link";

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

+ (NSDictionary *)eventFromURL:(NSURL *)url {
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
	return @{
		@"type" : type,
		@"data" : [payload isKindOfClass:NSDictionary.class] ? payload : @{},
	};
}

+ (TGWebAppBridgeAction)actionForEvent:(NSDictionary *)event {
	NSString *type = event[@"type"];
	if ([type isEqualToString:TGWebAppBridgeCloseType])
		return TGWebAppBridgeActionClose;
	if ([type isEqualToString:TGWebAppBridgeOpenLinkType] && [self linkURLForEvent:event])
		return TGWebAppBridgeActionOpenLink;
	return TGWebAppBridgeActionUnsupported;
}

+ (NSURL *)linkURLForEvent:(NSDictionary *)event {
	if (![event[@"type"] isEqualToString:TGWebAppBridgeOpenLinkType])
		return nil;
	NSDictionary *data = event[@"data"];
	NSString *link = [data isKindOfClass:NSDictionary.class] ? data[@"url"] : nil;
	if (![link isKindOfClass:NSString.class] || !link.length)
		return nil;
	NSURL *url = [NSURL URLWithString:link];
	return [self mayLoadURL:url] ? url : nil;
}

+ (BOOL)mayLoadURL:(NSURL *)url {
	NSString *scheme = url.scheme.lowercaseString;
	return [scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"];
}

@end
