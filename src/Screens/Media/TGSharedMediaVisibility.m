#import "TGSharedMediaVisibility.h"

#import "TGDisappearingMedia.h"
#import "TDLib.h"

BOOL TGSharedMediaShowsMessage(TDMessage *message) {
	if (!message.content || message.selfDestructType)
		return NO;
	return !TGMediaContentDisappears(message.content);
}
