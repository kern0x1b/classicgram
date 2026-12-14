#import "TGNotificationExceptionFields.h"
#import "TGNotificationException.h"
#import "TGStrings.h"

NSString *TGNotificationExceptionDetail(TGNotificationException *exception) {
	if (exception.isStory)
		return TGStr_Notifications_ExceptionsMuted();
	NSMutableArray *parts = [NSMutableArray array];
	[parts addObject:exception.muted ? TGStr_Notifications_ExceptionsMuted() : TGStr_Notifications_ExceptionsUnmuted()];
	[parts addObject:exception.showPreview ? TGStr_Notifications_ExceptionsPreviewOn() : TGStr_Notifications_ExceptionsPreviewOff()];
	if (exception.customSound)
		[parts addObject:TGStr_Notifications_ExceptionsCustomSound()];
	return [parts componentsJoinedByString:@", "];
}
