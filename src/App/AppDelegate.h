#import <UIKit/UIKit.h>

@class TGAppCoordinator;
void TGRedirectLogToFile(void);
void TGMemMark(NSString *tag);

@interface AppDelegate : UIResponder <UIApplicationDelegate>

@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) TGAppCoordinator *appCoordinator;

@end
