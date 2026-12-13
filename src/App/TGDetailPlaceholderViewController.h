#include <UIKit/UIKit.h>

// The placeholder shown in the detail pane of the split view on iPad when no chat is open.
@interface TGDetailPlaceholderViewController : UIViewController
@property (nonatomic, strong) UIImageView *wallpaperView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) id themeObserver;
@end
