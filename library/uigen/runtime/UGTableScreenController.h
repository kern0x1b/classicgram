#import <UIKit/UIKit.h>
#import "UGTableScreen.h"

typedef UGTableScreen *(^UGTableScreenBuilder)(void);

@interface UGTableScreenController : UITableViewController

@property (nonatomic, strong, readonly) UGTableScreen *screen;
@property (nonatomic, assign) CGFloat bottomOverlayHeight;

- (instancetype)initWithBuilder:(UGTableScreenBuilder)builder style:(UGTableStyle)style;
- (void)refreshScreen;
- (void)setSearchText:(NSString *)text;
- (void)focusSearchField;
- (void)focusRequestedField;
// Shakes every text field on screen, to show that the input was refused.
- (void)shakeTextFields;
- (CGRect)rectForRowWithIdentifier:(NSString *)identifier;
- (void)presentPhotoViewer;

@end
