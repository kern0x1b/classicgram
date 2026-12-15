#import "TGBubbleCellBase.h"
#import "TGChecklistTaskRowView.h"

@interface TGChecklistBubbleCell : TGBubbleCellBase

@property (nonatomic, strong, readonly) TGEmojiLabel *body;
@property (nonatomic, strong, readonly) UIButton *addButton;


@property (nonatomic, readonly) NSUInteger taskCount;
- (TGChecklistTaskRowView *)taskAtIndex:(NSUInteger)index;

@end
