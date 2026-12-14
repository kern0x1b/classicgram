#import "AppDelegate.h"
#import "TGAppCoordinator.h"
#import "TGAuthState.h"
#import "TGLaunchTiming.h"
#import "TGMemorySampler.h"
#import "TGTDLibStarter.h"
#if TG_INTERNAL_BUILD
#import "TGDebugHarness.h"
#endif

@interface AppDelegate ()

@property (nonatomic, strong) TGTDLibStarter *tdlibStarter;
#if TG_INTERNAL_BUILD
@property (nonatomic, strong) TGDebugHarness *debugHarness;
#endif

@end

@interface AppDelegate (Private)

- (void)buildWindowAndInitialUI;

@end
