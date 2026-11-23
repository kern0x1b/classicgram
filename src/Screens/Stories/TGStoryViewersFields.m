#import "TGStoryViewersFields.h"
#import "TGStoryHelpers.h"

NSString *TGStoryViewersTitle(NSDictionary *viewer) {
	NSString *name = TGStoryString(viewer, @"name");
	NSString *emoji = TGStoryString(viewer, @"emoji");
	return emoji.length > 0 ? [NSString stringWithFormat:@"%@  %@", name, emoji] : name;
}

NSString *TGStoryViewersSubtitle(NSDictionary *viewer) {
	return TGStoryAgeText((int)TGStoryNumber(viewer, @"date"));
}
