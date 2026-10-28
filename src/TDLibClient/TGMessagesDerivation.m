#import "TGMessagesDerivation.h"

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
