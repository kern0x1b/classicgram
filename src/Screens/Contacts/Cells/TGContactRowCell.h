#import <UIKit/UIKit.h>
#import "TGEmoji.h"
#import "TGTableSlot.h"

@interface TGContactRowCell : UITableViewCell <TGTableSlotCell>
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) TGEmojiLabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end
