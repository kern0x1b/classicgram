#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

extern const CGFloat kCallAvatarSide;

@interface TGCallListCell : UITableViewCell <TGTableSlotCell>
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UILabel *dateLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIImageView *arrowView;
@end
