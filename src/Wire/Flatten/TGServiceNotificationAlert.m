#import "TGServiceNotificationAlert.h"
#import "TGFlattenValues.h"

NSString *const TGServiceNotificationTextKey = @"text";
NSString *const TGServiceNotificationNeedsLogOutKey = @"needsLogOut";

static NSString *TGServiceNotificationText(NSDictionary *content) {
	if (![content isKindOfClass:NSDictionary.class])
		return nil;
	id formatted = TGFlattenDictOf(content)[@"text"] ?: TGFlattenDictOf(content)[@"caption"];
	if ([formatted isKindOfClass:NSDictionary.class])
		formatted = TGFlattenDictOf(((NSDictionary *) formatted))[@"text"];
	if (![formatted isKindOfClass:NSString.class])
		return nil;
	NSString *text = [formatted stringByTrimmingCharactersInSet:
		[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	return TGFlattenLength(text) ? text : nil;
}

NSDictionary *TGServiceNotificationAlert(NSDictionary *update) {
	if (![update isKindOfClass:NSDictionary.class])
		return nil;
	NSString *text = TGServiceNotificationText(TGFlattenDictOf(update)[@"content"]);
	if (!text)
		return nil;
	id type = TGFlattenDictOf(update)[@"type"];
	BOOL needsLogOut = [type isKindOfClass:NSString.class] &&
		[(NSString *) type hasPrefix:@"AUTH_KEY_DROP_"];
	return @{
		TGServiceNotificationTextKey : text,
		TGServiceNotificationNeedsLogOutKey : @(needsLogOut),
	};
}
