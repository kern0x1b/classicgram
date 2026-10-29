#import "TGQuoteEntitySelection.h"
#import "TGMessageModel.h"

NSArray<TDTextEntity *> *TGQuoteEntitiesForSelectedRange(NSArray<TDTextEntity *> *entities, NSRange range) {
	if (![entities isKindOfClass:NSArray.class] || range.length == 0)
		return @[];

	NSInteger selectionStart = (NSInteger)range.location;
	NSInteger selectionEnd = (NSInteger)NSMaxRange(range);
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray array];
	for (TDTextEntity *entity in entities) {
		if (![entity isKindOfClass:TDTextEntity.class])
			continue;

		NSInteger entityStart = entity.offset;
		NSInteger entityEnd = entityStart + entity.length;
		NSInteger overlapStart = MAX(entityStart, selectionStart);
		NSInteger overlapEnd = MIN(entityEnd, selectionEnd);
		if (overlapEnd <= overlapStart)
			continue;

		TDTextEntity *shifted = TGTypedEntityMake(overlapStart - selectionStart, overlapEnd - overlapStart,
			entity.type.rawJSON);
		if (shifted)
			[out addObject:shifted];
	}
	return out;
}
