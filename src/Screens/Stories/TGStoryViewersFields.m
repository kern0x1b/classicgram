#import "TGStoryViewersFields.h"
#import "TGStoryViewer.h"
#import "TGStoryHelpers.h"

NSString *TGStoryViewersTitle(TGStoryViewer *viewer) {
	NSString *emoji = viewer.emoji;
	return emoji.length > 0 ? [NSString stringWithFormat:@"%@  %@", viewer.name, emoji] : viewer.name;
}

NSString *TGStoryViewersSubtitle(TGStoryViewer *viewer) {
	return TGStoryAgeText((int)viewer.date);
}
