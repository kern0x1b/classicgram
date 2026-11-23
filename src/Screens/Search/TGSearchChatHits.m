#import "TGSearchChatHits.h"

NSArray *TGSearchChatHitsMerged(NSArray *localHits, NSArray *existingHits) {
	NSMutableSet *seen = [NSMutableSet set];
	NSMutableArray *merged = [NSMutableArray arrayWithCapacity:localHits.count + existingHits.count];
	for (NSDictionary *row in [localHits arrayByAddingObjectsFromArray:existingHits]) {
		NSNumber *chatId = row[@"chatId"];
		if (!chatId || [seen containsObject:chatId])
			continue;
		[seen addObject:chatId];
		[merged addObject:row];
	}
	return merged;
}
