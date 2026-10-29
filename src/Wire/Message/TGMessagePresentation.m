#import "TGMessagePresentation.h"

@implementation TGMessagePresentation

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat {
	self = [super init];
	if (self) {
		_message = message;
		_flat = [flat copy];
	}
	return self;
}

@end
