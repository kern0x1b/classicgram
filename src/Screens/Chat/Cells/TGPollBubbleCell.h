#import "TGBubbleCellBase.h"
#import "TGPollOptionRowView.h"

#import "TGEmojiLabel.h"

@interface TGPollBubbleCell : TGBubbleCellBase

@property (nonatomic, strong, readonly) TGEmojiLabel *body;
@property (nonatomic, strong, readonly) UILabel *subtitle;
@property (nonatomic, strong, readonly) UIButton *addButton;

@property (nonatomic, readonly) NSUInteger optionCount;

@end
