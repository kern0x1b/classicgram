#import "TGNotificationExceptionFields.h"
#import "TGStrings.h"

long long TGNotificationExceptionId(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

NSString *TGNotificationExceptionTitle(id title) {
	return [title isKindOfClass:[NSString class]] && [title length] ? title : TGStr_ChatList_UnnamedChat();
}

NSString *TGNotificationExceptionDetail(id muted, id showPreview, id customSound, id stories) {
	if ([stories boolValue])
		return TGStr_Notifications_ExceptionsMuted();
	NSMutableArray *parts = [NSMutableArray array];
	[parts addObject:[muted boolValue] ? TGStr_Notifications_ExceptionsMuted() : TGStr_Notifications_ExceptionsUnmuted()];
	if (showPreview)
		[parts addObject:[showPreview boolValue] ? TGStr_Notifications_ExceptionsPreviewOn() : TGStr_Notifications_ExceptionsPreviewOff()];
	if ([customSound boolValue])
		[parts addObject:TGStr_Notifications_ExceptionsCustomSound()];
	return [parts componentsJoinedByString:@", "];
}
