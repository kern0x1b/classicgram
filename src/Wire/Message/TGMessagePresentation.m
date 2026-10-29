#import "TGMessagePresentation.h"
#import "TGMessageModel.h"

@implementation TGMessagePresentation

+ (nullable instancetype)presentationOfFlat:(nullable NSDictionary *)flat {
	return flat ? [[self alloc] initWithMessage:TGMessageModel(flat) flat:flat] : nil;
}

- (instancetype)initWithMessage:(TDMessage *)message flat:(NSDictionary *)flat {
	self = [super init];
	if (self) {
		_message = message;
		_flat = [flat copy];
	}
	return self;
}

- (BOOL)isEqual:(id)object {
	return [object isKindOfClass:TGMessagePresentation.class] && [self.flat isEqualToDictionary:[object flat]];
}

- (NSUInteger)hash {
	return self.flat.hash;
}

@end
