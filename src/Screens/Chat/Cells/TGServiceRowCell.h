#import "TGMessageRowCell.h"
@class TGEmojiLabel;

@interface TGServiceRowCell : TGMessageRowCell

@property (nonatomic, strong, readonly) UIView *plate;
@property (nonatomic, strong, readonly) TGEmojiLabel *body;
@property (nonatomic, strong, readonly) UIImageView *picture;

@end
