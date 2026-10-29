#import "TGPollUpdateMerge.h"
#import "TDLib.h"
#import "TGMessageModel.h"

TDMessage *TGMessagePollUpdated(TDMessage *message, TDPoll *poll) {
	if (![poll isKindOfClass:TDPoll.class] || !poll.identifier || ![message.content isKindOfClass:TDMessagePoll.class])
		return message;
	TDMessagePoll *content = (TDMessagePoll *)message.content;
	if (content.poll.identifier != poll.identifier)
		return message;
	if ([content.poll.rawJSON isEqualToDictionary:poll.rawJSON])
		return message;
	return [message withContent:[content withPoll:poll]];
}

NSArray *TGMessagesWithUpdatedPoll(NSArray *messages, TDPoll *poll, NSIndexSet **changedIndexes) {
	if (changedIndexes)
		*changedIndexes = [NSIndexSet indexSet];
	if (![messages isKindOfClass:NSArray.class] || ![poll isKindOfClass:TDPoll.class])
		return messages;

	NSMutableIndexSet *changed = [NSMutableIndexSet indexSet];
	NSMutableArray *merged = [messages mutableCopy];
	for (NSUInteger index = 0; index < merged.count; index++) {
		id message = merged[index];
		TDMessage *typed = TGMessageModel(message);
		TDMessage *updated = TGMessagePollUpdated(typed, poll);
		if (!typed || updated == typed)
			continue;
		if ([message isKindOfClass:TDMessage.class]) {
			merged[index] = updated;
		} else {
			NSMutableDictionary *flat = [message mutableCopy];
			flat[TGMessageModelKey] = updated;
			merged[index] = [flat copy];
		}
		[changed addIndex:index];
	}

	if (!changed.count)
		return messages;
	if (changedIndexes)
		*changedIndexes = [changed copy];
	return [merged copy];
}
