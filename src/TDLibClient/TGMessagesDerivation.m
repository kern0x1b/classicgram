#import "TGMessagesDerivation.h"
#import "TDLib.h"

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

TDFormattedText *TGMessagesFormattedText(NSString *text, NSArray *wireEntities) {
	return [[TDFormattedText alloc] initWithText:text ?: @"" entities:TGMessagesTypedEntities(wireEntities)];
}

NSArray<TDTextEntity *> *TGMessagesTypedEntities(NSArray *wireEntities) {
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray array];
	for (NSDictionary *entity in wireEntities) {
		TDTextEntity *typed = [TDTextEntity objectWithJSON:entity];
		if (typed)
			[out addObject:typed];
	}
	return out;
}

NSArray *TGMessagesWireEntities(NSArray<TDTextEntity *> *typedEntities) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDTextEntity *entity in typedEntities) {
		if (entity.rawJSON)
			[out addObject:entity.rawJSON];
	}
	return out;
}

TDInputMessageText *TGMessagesTextContent(NSString *text, NSArray *wireEntities, BOOL clearDraft) {
	return [[TDInputMessageText alloc] initWithText:TGMessagesFormattedText(text, wireEntities)
								 linkPreviewOptions:nil
										 clearDraft:clearDraft];
}

TDInputMessageReplyTo *TGMessagesReplyTo(int64_t replyToId, NSString *quoteText,
	NSArray *wireQuoteEntities, NSInteger quotePosition) {
	if (replyToId == 0)
		return nil;
	TDInputTextQuote *quote = nil;
	if (quoteText.length)
		quote = [[TDInputTextQuote alloc] initWithText:TGMessagesFormattedText(quoteText, wireQuoteEntities)
											  position:(int32_t)quotePosition];
	return [[TDInputMessageReplyToMessage alloc] initWithMessageId:replyToId
															 quote:quote
												   checklistTaskId:0
													  pollOptionId:@""];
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
