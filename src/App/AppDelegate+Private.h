#import "AppDelegate.h"
#import "TGAppCoordinator.h"
#import "TGAuthState.h"
#import "TGLaunchTiming.h"
#import "TGMemorySampler.h"
#import "TGTDLibStarter.h"

extern void TGEmojiPurgeImages(void);

@protocol TGTabBarHitTesting <NSObject>
- (int)indexForLocation:(CGPoint)location;
- (int)tabForSlot:(int)slot;
@end

@interface AppDelegate ()

@property (nonatomic, strong) TGTDLibStarter *tdlibStarter;

@end

@interface AppDelegate (Private)

- (void)buildWindowAndInitialUI;
- (BOOL)handleDebugHarnessURL:(NSURL *)url;
- (void)installHarnessCommandWatcher;
- (UIViewController *)topControllerOnScreen;
- (UIViewController *)presentedControllerOnScreen;
- (UITabBarController *)tabControllerForHarness;
- (UITableView *)firstTableViewIn:(UIView *)root;
- (UIScrollView *)deepestScrollViewIn:(UIView *)root;
- (UIView *)firstResponderUnder:(UIView *)view;
- (UISearchBar *)searchBarUnder:(UIView *)view;
- (void)fireGestureRecognizer:(UIGestureRecognizer *)recognizer;

@end
