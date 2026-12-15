#import "TGServiceNotificationAlert.h"
#import "TDLib.h"
#import "TGMessagesDerivation.h"
#import "TGMessagePreview.h"

NSDictionary *TGServiceNotificationAlert(TDUpdateServiceNotification *update) {
	TDFormattedText *formatted = TGMessageContentText(update.content) ?: TGMessageContentCaption(update.content);
	NSString *text = [formatted.text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!text.length)
		return nil;
	return @{
		@"text" : text,
		@"needsLogOut" : @([update.type hasPrefix:@"AUTH_KEY_DROP_"]),
	};
}
