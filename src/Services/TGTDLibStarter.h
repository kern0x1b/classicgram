#import <Foundation/Foundation.h>

@interface TGTDLibStarter : NSObject

- (void)scheduleStartWaitingForFirstLayout:(BOOL)waitsForFirstLayout;
- (void)deferStart;
- (void)startIfPending;
- (void)startIfDeferred;

@end
