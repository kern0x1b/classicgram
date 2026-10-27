#import <UIKit/UIKit.h>
#import "TGTableScreen.h"

typedef TGTableScreen *(^TGTableScreenBuilder)(void);

@interface TGTableScreenController : UITableViewController

@property (nonatomic, strong, readonly) TGTableScreen *screen;
@property (nonatomic, assign) CGFloat bottomOverlayHeight;

- (instancetype)initWithBuilder:(TGTableScreenBuilder)builder style:(TGTableStyle)style;
- (void)refreshScreen;
- (void)setSearchText:(NSString *)text;
- (void)focusSearchField;
- (void)focusRequestedField;
- (CGRect)rectForRowWithIdentifier:(NSString *)identifier;

@end
