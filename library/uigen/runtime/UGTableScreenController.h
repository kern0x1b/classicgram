#import <UIKit/UIKit.h>
#import "UGTableScreen.h"

typedef UGTableScreen *(^UGTableScreenBuilder)(void);

@interface UGTableScreenController : UITableViewController

@property (nonatomic, strong, readonly) UGTableScreen *screen;
@property (nonatomic, assign) CGFloat bottomOverlayHeight;
@property (nonatomic, assign, readonly) CGRect selectedRowRect;
@property (nonatomic, assign, readonly) CGFloat groupedInset;

- (instancetype)initWithBuilder:(UGTableScreenBuilder)builder style:(UGTableStyle)style;
- (void)refreshScreen;
- (void)scrollToTopAnimated:(BOOL)animated;
- (void)scrollToSectionWithIdentifier:(NSString *)identifier animated:(BOOL)animated;
- (void)resignTextEditing;
- (void)setSearchText:(NSString *)text;
- (void)focusSearchField;
- (void)focusRequestedField;
- (void)shakeTextFields;
- (CGRect)rectForRowWithIdentifier:(NSString *)identifier;
- (CGRect)windowRectForBottomButton;
- (CGRect)windowRectForRightBarItemAtIndex:(NSInteger)index;
- (void)presentPhotoViewer;

@end
