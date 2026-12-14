#import "TGChatLayoutMetrics.h"

@implementation TGChatLayoutMetrics

- (instancetype)initWithBubbleCornerRadius:(CGFloat)bubbleCornerRadius
						  bubbleBorderWidth:(CGFloat)bubbleBorderWidth
								checksSize:(CGSize)checksSize
						  reactionRowHeight:(CGFloat)reactionRowHeight
								measureText:(TGChatLayoutTextMeasure)measureText {
	self = [super init];
	if (!self)
		return nil;

	_bubbleCornerRadius = bubbleCornerRadius;
	_bubbleBorderWidth = bubbleBorderWidth;
	_checksSize = checksSize;
	_reactionRowHeight = reactionRowHeight;
	_measureText = [measureText copy];
	return self;
}

@end
