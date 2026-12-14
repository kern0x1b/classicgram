#import "TGStoryArea.h"
#import "TDLib.h"

@implementation TGStoryArea

- (instancetype)initWithStoryArea:(TDStoryArea *)area {
	self = [super init];
	if (self) {
		_type = area.type;
		_position = area.position;
	}
	return self;
}

+ (NSArray<TGStoryArea *> *)areasOfStoryAreas:(NSArray<TDStoryArea *> *)areas {
	NSMutableArray<TGStoryArea *> *out = [NSMutableArray arrayWithCapacity:areas.count];
	for (TDStoryArea *area in areas)
		[out addObject:[[TGStoryArea alloc] initWithStoryArea:area]];
	return out;
}

@end
