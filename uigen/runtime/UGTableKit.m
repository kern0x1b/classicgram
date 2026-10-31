#import "UGTableKit.h"

static id<UGTableEnvironment> sharedEnvironment;

@implementation UGTableKit

+ (void)setEnvironment:(id<UGTableEnvironment>)environment {
	sharedEnvironment = environment;
}

+ (id<UGTableEnvironment>)environment {
	if (!sharedEnvironment)
		[NSException raise:NSInternalInconsistencyException format:@"the table kit has no environment; the app sets one at launch"];
	return sharedEnvironment;
}

@end
