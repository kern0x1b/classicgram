#import "TGMessageIndex.h"
#import "TDLib.h"
#import "TGMessagePresentation.h"

NSUInteger TGIndexOfMessageWithId(NSArray<TGMessagePresentation *> *messages, int64_t messageId) {
	for (NSUInteger i = 0; i < messages.count; i++) {
		if (messages[i].message.identifier == messageId)
			return i;
	}
	return NSNotFound;
}
