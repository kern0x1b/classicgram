#import "TGPendingFunction.h"

@implementation TGPendingFunction

+ (instancetype)pendingWithFunction:(TDFunction *)function extra:(NSString *)extra {
	TGPendingFunction *pending = [[TGPendingFunction alloc] init];
	pending->_function = function;
	pending->_extra = [extra copy];
	return pending;
}

@end
