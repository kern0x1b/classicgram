#include <UIKit/UIKit.h>
#include "UIKit/UIKit.h"
extern const int kTabIndexContacts;
extern const int kTabIndexCalls;
extern const int kTabIndexChats;
extern const int kTabIndexSettings;

@interface RootViewController : UITabBarController

- (void)updateUnreadBadge;

+ (BOOL)callsTabEnabled;
+ (void)setCallsTabEnabled:(BOOL)enabled;
+ (NSArray *)defaultVisibleTabs;

- (UINavigationController *)navigationControllerForTab:(int)tab;
- (void)selectTab:(int)tab;

+ (RootViewController *)splitRootController;

+ (BOOL)isSplitLayoutActive;
- (BOOL)isSplitLayoutActive;

- (UISplitViewController *)splitLayoutController;

+ (void)forgetSplitLayout;

+ (BOOL)iconBadgeWasPushed;

+ (UINavigationController *)detailNavigationController;
- (UINavigationController *)detailNavigationController;

+ (BOOL)presentInDetail:(UIViewController *)controller;
- (BOOL)presentInDetail:(UIViewController *)controller;

+ (BOOL)pushInDetail:(UIViewController *)controller;
- (BOOL)pushInDetail:(UIViewController *)controller;

+ (void)showDetailEmptyState;
- (void)showDetailEmptyState;

@end
