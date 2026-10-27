#import "TGChatRowFontCache.h"

@implementation TGChatRowFontCache {
	TGChatRowFontFactory _factory;
	NSMutableArray *_fonts;
	double _delta;
	BOOL _hasDelta;
}

- (instancetype)initWithFactory:(TGChatRowFontFactory)factory {
	self = [super init];
	if (self) {
		_factory = [factory copy];
		_fonts = [NSMutableArray array];
	}
	return self;
}

- (id)fontForRole:(TGChatRowFontRole)role delta:(double)delta {
	if (!_hasDelta || delta != _delta) {
		_hasDelta = YES;
		_delta = delta;
		[_fonts removeAllObjects];
		for (NSInteger index = 0; index < TGChatRowFontRoleCount; index++)
			[_fonts addObject:[NSNull null]];
	}
	id font = _fonts[(NSUInteger)role];
	if (font == [NSNull null]) {
		font = _factory(role, delta);
		_factoryCalls++;
		_fonts[(NSUInteger)role] = font;
	}
	return font;
}

@end
