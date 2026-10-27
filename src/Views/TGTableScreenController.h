#import <UIKit/UIKit.h>
#import "TGTableScreen.h"

typedef TGTableScreen *(^TGTableScreenBuilder)(void);

@interface TGTableScreenController : UITableViewController

@property (nonatomic, strong, readonly) TGTableScreen *screen;

- (instancetype)initWithBuilder:(TGTableScreenBuilder)builder style:(TGTableStyle)style;
- (void)refreshScreen;
- (void)focusRequestedField;
- (CGRect)rectForRowWithIdentifier:(NSString *)identifier;

@end
