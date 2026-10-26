#import <UIKit/UIKit.h>
#import "TGTableScreen.h"

typedef TGTableScreen *(^TGTableScreenBuilder)(void);

@interface TGTableScreenController : UITableViewController

@property (nonatomic, strong, readonly) TGTableScreen *screen;

- (instancetype)initWithBuilder:(TGTableScreenBuilder)builder;
- (void)refreshScreen;

@end
