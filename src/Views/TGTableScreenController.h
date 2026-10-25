#import <UIKit/UIKit.h>
#import "TGTableScreen.h"

@interface TGTableScreenController : UITableViewController

@property (nonatomic, strong, readonly) TGTableScreen *screen;

- (instancetype)initWithScreen:(TGTableScreen *)screen;
- (void)reloadWithScreen:(TGTableScreen *)screen;

@end
