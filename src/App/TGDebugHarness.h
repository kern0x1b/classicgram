#import <Foundation/Foundation.h>

@class TGAppCoordinator;

@interface TGDebugHarness : NSObject

- (instancetype)initWithCoordinator:(TGAppCoordinator *)coordinator;
- (void)installHarnessCommandWatcher;
- (BOOL)handleDebugHarnessURL:(NSURL *)url;

@end
