#import <UIKit/UIKit.h>
#import "TGDateLabel.h"
#import "TGTableSlot.h"

@interface TGTopicCell : UITableViewCell <TGTableSlotCell>

@property (nonatomic, assign) int32_t topicId;
@property (nonatomic, strong) UIImageView *avatar;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *previewLabel;
@property (nonatomic, strong) TGDateLabel *dateLabel;
@property (nonatomic, strong) UIImageView *badgeBackground;
@property (nonatomic, strong) UILabel *badge;
@property (nonatomic, strong) UIImageView *arrow;
@property (nonatomic, strong) UIImageView *pinIcon;
@property (nonatomic, strong) UIImageView *muteIcon;
- (void)applyBadgeShadowForHighlight:(BOOL)highlighted;

@end
