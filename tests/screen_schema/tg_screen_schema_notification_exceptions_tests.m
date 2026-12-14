#import "tg_screen_schema_notification_exceptions_tests.h"
#import <Foundation/Foundation.h>
#import "TGNotificationException.h"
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
	NSString *unmutedPreviewOff = [[NSArray arrayWithObjects:unmuted, previewOff, nil] componentsJoinedByString:@", "];

	TGNotificationException *named = [TGNotificationException chatExceptionWithChatId:55 title:@"Alice" muted:NO showPreview:NO customSound:NO];
	TGNotificationException *emptyTitle = [TGNotificationException chatExceptionWithChatId:56 title:@"" muted:NO showPreview:NO customSound:NO];
	TGNotificationException *missingTitle = [TGNotificationException chatExceptionWithChatId:57 title:nil muted:NO showPreview:NO customSound:NO];

	TGTestExpectTrue(&outcome, named.chatId == 55, "an exception's chat id is kept");
	TGTestExpectTrue(&outcome, [named.title isEqualToString:@"Alice"], "a named chat keeps its title");
	TGTestExpectTrue(&outcome, [emptyTitle.title isEqualToString:TGStr_ChatList_UnnamedChat()],
		"a chat with an empty title reads as an unnamed chat");
	TGTestExpectTrue(&outcome, [missingTitle.title isEqualToString:TGStr_ChatList_UnnamedChat()],
		"a chat with a missing title reads as an unnamed chat");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionDetail([TGNotificationException storyExceptionWithChatId:1 title:@"S"]) isEqualToString:muted],
		"a story exception is always shown as muted");
	TGTestExpectTrue(&outcome, [TGNotificationExceptionDetail(named) isEqualToString:unmutedPreviewOff],
		"an unmuted chat with the preview off lists the unmuted state and the preview state");
	TGTestExpectTrue(&outcome,
		[TGNotificationExceptionDetail([TGNotificationException chatExceptionWithChatId:2 title:@"B" muted:YES showPreview:NO customSound:YES]) isEqualToString:mutedPreviewOffSound],
		"a chat whose preview is off with a custom sound lists every override");
	TGTestExpectTrue(&outcome,
		[TGNotificationExceptionDetail([TGNotificationException chatExceptionWithChatId:3 title:@"C" muted:NO showPreview:YES customSound:NO]) isEqualToString:unmutedPreviewOn],
		"a chat with the preview on lists the unmuted state and the preview state");

	return outcome;
}
