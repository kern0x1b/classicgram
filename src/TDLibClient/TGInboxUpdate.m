#import "TGInboxUpdate.h"

@implementation TGInboxUpdate

- (instancetype)initWithRaw:(NSDictionary *)raw typed:(TDObject *)typed {
	self = [super init];
	if (self) {
		_raw = raw;
		_typed = typed;
	}
	return self;
}

@end
