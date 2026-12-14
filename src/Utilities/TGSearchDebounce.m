#import "TGSearchDebounce.h"

const NSTimeInterval TGSearchInputDebounce = 0.35;

@implementation NSObject (TGSearchDebounce)

- (void)tg_scheduleSearch:(SEL)search {
	[self tg_cancelSearch:search];
	[self performSelector:search withObject:nil afterDelay:TGSearchInputDebounce];
}

- (void)tg_cancelSearch:(SEL)search {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:search object:nil];
}

@end
