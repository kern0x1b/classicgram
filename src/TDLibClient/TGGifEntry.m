#import "TGGifEntry.h"

@implementation TGGifEntry

- (instancetype)initWithAnimation:(TDAnimation *)animation queryId:(int64_t)queryId resultId:(NSString *)resultId {
	self = [super init];
	if (self) {
		_animation = animation;
		_queryId = queryId;
		_resultId = [resultId copy];
	}
	return self;
}

@end
