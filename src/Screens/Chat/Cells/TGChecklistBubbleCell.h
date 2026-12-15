#import "TGBubbleCellBase.h"
#import "TGChecklistTaskRowView.h"

#import "TGEmojiLabel.h"

@interface TGChecklistBubbleCell : TGBubbleCellBase

@property (nonatomic, strong, readonly) TGEmojiLabel *body;
@property (nonatomic, strong, readonly) UIButton *addButton;

@property (nonatomic, readonly) NSUInteger taskCount;

@end
