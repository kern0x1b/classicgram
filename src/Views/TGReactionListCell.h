#import <UIKit/UIKit.h>
@class TGEmojiLabel;
#import "TGTableSlot.h"

@interface TGReactionListCell : UITableViewCell <TGTableSlotCell>

@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) TGEmojiLabel *emojiLabel;

@end
