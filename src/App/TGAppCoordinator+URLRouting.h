#import "TGAppCoordinator.h"

extern const NSInteger kAppLanguagePackAlertTag;
extern const NSInteger kAppJoinLinkAlertTag;
extern const NSInteger kAppBotStartAlertTag;

@interface TGAppCoordinator (URLRouting) <UIAlertViewDelegate>

- (BOOL)handleAppURL:(NSURL *)url;
- (UINavigationController *)navigationControllerForPush;

@end
