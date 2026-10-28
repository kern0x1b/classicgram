#import "TGMessagesDerivation.h"
#import "TDFormattedText.h"
#import "TDInputChecklistTask.h"
#import "TDMessageSchedulingStateSendAtDate.h"
#import "TDMessageSchedulingStateSendWhenOnline.h"

BOOL TGMessagesContainsMessageId(NSArray *messages, int64_t messageId) {
	for (id message in messages) {
		if (![message isKindOfClass:NSDictionary.class])
			continue;
		id identifier = message[@"id"];
		if ([identifier isKindOfClass:NSNumber.class] && [identifier longLongValue] == messageId)
			return YES;
	}
	return NO;
}

TDFormattedText *TGMessagesPlainFormattedText(NSString *text) {
	return [[TDFormattedText alloc] initWithText:text ?: @"" entities:@[]];
}

NSArray<TDInputChecklistTask *> *TGMessagesInputChecklistTasks(NSArray *tasks) {
	NSMutableArray<TDInputChecklistTask *> *inputTasks = [NSMutableArray arrayWithCapacity:tasks.count];
	for (id task in tasks) {
		if (![task isKindOfClass:NSDictionary.class])
			return nil;
		id identifier = task[@"id"];
		id text = task[@"text"];
		if (![identifier isKindOfClass:NSNumber.class] || ![text isKindOfClass:NSString.class])
			return nil;
		[inputTasks addObject:[[TDInputChecklistTask alloc] initWithIdentifier:[identifier intValue]
																		  text:TGMessagesPlainFormattedText(text)]];
	}
	return inputTasks;
}

TDMessageSchedulingState *TGMessagesSchedulingState(BOOL whenOnline, NSTimeInterval sendDate) {
	if (whenOnline && sendDate <= 0)
		return (TDMessageSchedulingState *)[[TDMessageSchedulingStateSendWhenOnline alloc] init];
	return [[TDMessageSchedulingStateSendAtDate alloc] initWithSendDate:(int32_t)sendDate repeatPeriod:0];
}
