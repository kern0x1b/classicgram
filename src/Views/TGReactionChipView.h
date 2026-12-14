#import <UIKit/UIKit.h>
@class TGEmojiLabel;

@interface TGReactionChipView : UIControl

@property (nonatomic, strong) UIImageView *plateView;
@property (nonatomic, strong) TGEmojiLabel *emojiLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UILabel *tagLabelView;
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, copy) NSString *tagLabel;
@property (nonatomic, assign) BOOL chosen;
@property (nonatomic, assign) BOOL custom;
@property (nonatomic, assign) BOOL paid;

@end
