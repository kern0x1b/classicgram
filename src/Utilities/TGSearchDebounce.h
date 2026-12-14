#import <Foundation/Foundation.h>

extern const NSTimeInterval TGSearchInputDebounce;

@interface NSObject (TGSearchDebounce)

- (void)tg_scheduleSearch:(SEL)search;
- (void)tg_cancelSearch:(SEL)search;

@end
