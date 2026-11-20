#import "tg_screen_schema_notification_exceptions_tests.h"
#import <Foundation/Foundation.h>
#import "TGNotificationExceptionFields.h"
#import "TGStrings.h"

TGTestOutcome TGScreenSchemaNotificationExceptionsTestFields(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *muted = TGStr_Notifications_ExceptionsMuted();
	NSString *unmuted = TGStr_Notifications_ExceptionsUnmuted();
	NSString *previewOn = TGStr_Notifications_ExceptionsPreviewOn();
	NSString *previewOff = TGStr_Notifications_ExceptionsPreviewOff();
	NSString *customSound = TGStr_Notifications_ExceptionsCustomSound();

	NSString *mutedPreviewOffSound = [[NSArray arrayWithObjects:muted, previewOff, customSound, nil] componentsJoinedByString:@", "];
	NSString *unmutedPreviewOn = [[NSArray arrayWithObjects:unmuted, previewOn, nil] componentsJoinedByString:@", "];

	TGTestExpectTrue(&outcome, TGNotificationExceptionId(@55) == 55, "an exception id is read as a number");
	TGTestExpectTrue(&outcome, TGNotificationExceptionId(nil) == 0, "a missing exception id reads as zero");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionTitle(@"Alice") isEqualToString:@"Alice"], "a named chat keeps its title");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionTitle(@"") isEqualToString:TGStr_ChatList_UnnamedChat()],
		"a chat with an empty title reads as an unnamed chat");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionTitle(nil) isEqualToString:TGStr_ChatList_UnnamedChat()],
		"a chat with a missing title reads as an unnamed chat");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionDetail(@YES, nil, nil, @YES) isEqualToString:muted],
		"a story exception is always shown as muted");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionDetail(@NO, nil, nil, @NO) isEqualToString:unmuted],
		"an unmuted chat with no preview or custom sound reads as unmuted");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionDetail(@YES, @NO, @YES, @NO) isEqualToString:mutedPreviewOffSound],
		"a chat whose preview is off with a custom sound lists every override");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionDetail(@NO, @YES, nil, @NO) isEqualToString:unmutedPreviewOn],
		"a chat with the preview on lists the muted override and the preview override");

	return outcome;
}
