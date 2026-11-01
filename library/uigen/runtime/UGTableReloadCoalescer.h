#import <UIKit/UIKit.h>

@interface UGTableReloadCoalescer : NSObject

- (instancetype)initWithTableView:(UITableView *)tableView;
- (void)setNeedsReload;

@property (nonatomic, readonly) BOOL reloadPending;

@end
