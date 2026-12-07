#import "TGFolderSummaries.h"

NSArray *TGFolderSummariesRemovingId(NSArray *summaries, NSNumber *folderId) {
	if (!summaries)
		return @[];

	NSMutableArray *kept = [NSMutableArray arrayWithCapacity:summaries.count];
	BOOL removed = NO;
	for (id summary in summaries) {
		if ([summary isKindOfClass:NSDictionary.class] &&
				[summary[@"id"] isEqual:folderId]) {
			removed = YES;
			continue;
		}
		[kept addObject:summary];
	}
	if (!removed)
		return summaries;
	return kept;
}
