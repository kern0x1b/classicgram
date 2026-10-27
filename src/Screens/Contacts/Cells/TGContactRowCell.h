#import <UIKit/UIKit.h>
#import "TGEmoji.h"
#import "TGTableSlot.h"

@interface TGContactRowCell : UITableViewCell <TGTableSlotCell>
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) TGEmojiLabel *titleLabel;
@property (nonatomic, strong) TGEmojiLabel *secondTitleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIImageView *premiumView;
@property (nonatomic, strong) UIImageView *verifiedLabel;
@property (nonatomic, strong) UILabel *closeFriendLabel;
@end
