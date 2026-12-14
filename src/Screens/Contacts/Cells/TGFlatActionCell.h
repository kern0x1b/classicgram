#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGFlatActionCell : UITableViewCell <TGTableSlotCell>
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImageView *iconView;
@end
