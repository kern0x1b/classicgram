#import "TGFlattenContext.h"
#import "TGBase64.h"

@implementation TGFlattenContext
@end

NSData *TGCliBase64(id value) {
	return TGBase64Decode(value);
}

NSTimeInterval TGDestructDeadlineFromRemaining(NSTimeInterval remainingSeconds, NSTimeInterval now) {
	return remainingSeconds > 0 ? now + remainingSeconds : 0;
}

NSTimeInterval TGRemainingSecondsUntilDestruct(NSTimeInterval deadline, NSTimeInterval now) {
	if (deadline <= 0)
		return 0;
	NSTimeInterval remaining = deadline - now;
	return remaining > 0 ? remaining : 0;
}
