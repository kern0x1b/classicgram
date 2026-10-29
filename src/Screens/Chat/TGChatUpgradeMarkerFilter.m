#import "TGChatUpgradeMarkerFilter.h"
#import "TGMessagePresentation.h"

BOOL TGMessageIsChatUpgradeMarker(TGMessagePresentation *message) {
	NSString *kind = message.flat[@"kind"];
	return [kind isEqualToString:@"messageChatUpgradeTo"] ||
		[kind isEqualToString:@"messageChatUpgradeFrom"];
}

NSArray<TGMessagePresentation *> *TGMessagesWithChatUpgradeMarkersRemoved(NSArray<TGMessagePresentation *> *messages) {
	if (!messages.count)
		return messages;

	BOOL anyMarker = NO;
	for (TGMessagePresentation *message in messages) {
		if (TGMessageIsChatUpgradeMarker(message)) {
			anyMarker = YES;
			break;
		}
	}
	if (!anyMarker)
		return messages;

	NSMutableArray<TGMessagePresentation *> *filtered = [NSMutableArray arrayWithCapacity:messages.count];
	for (TGMessagePresentation *message in messages)
		if (!TGMessageIsChatUpgradeMarker(message))
			[filtered addObject:message];
	return filtered;
}
