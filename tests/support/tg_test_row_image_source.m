#import "tg_test_row_image_source.h"

@implementation TGTestRowImageSource {
	int64_t _identifier;
}

+ (instancetype)sourceWithIdentifier:(int64_t)identifier {
	static NSMutableDictionary *sources = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		sources = [NSMutableDictionary dictionary];
	});
	NSNumber *key = @(identifier);
	TGTestRowImageSource *source = sources[key];
	if (!source) {
		source = [[self alloc] init];
		source->_identifier = identifier;
		sources[key] = source;
	}
	return source;
}

- (UIImage *)rowImageForTitle:(NSString *)title {
	return nil;
}

- (CGFloat)rowImageHeight {
	return 44;
}

- (CGFloat)rowImageCornerRadius {
	return 4;
}

@end
