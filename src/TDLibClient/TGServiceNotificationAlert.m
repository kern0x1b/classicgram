#import "TGServiceNotificationAlert.h"
#import "TDLib.h"
#import "TGMessagesDerivation.h"

NSString *const TGServiceNotificationTextKey = @"text";
NSString *const TGServiceNotificationNeedsLogOutKey = @"needsLogOut";

NSDictionary *TGServiceNotificationAlert(TDUpdateServiceNotification *update) {
	TDFormattedText *formatted = TGMessageContentText(update.content) ?: TGMessageContentCaption(update.content);
	NSString *text = [formatted.text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!text.length)
		return nil;
	return @{
		TGServiceNotificationTextKey : text,
		TGServiceNotificationNeedsLogOutKey : @([update.type hasPrefix:@"AUTH_KEY_DROP_"]),
	};
}
