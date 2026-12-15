#import "tg_layout_test_metrics.h"

TGChatLayoutMetrics *TGChatLayoutTestMetrics(void) {
	return [[TGChatLayoutMetrics alloc]
		initWithBubbleCornerRadius:10.0f
				 bubbleBorderWidth:1.0f
						checksSize:CGSizeMake(16.0f, 10.0f)
				 reactionRowHeight:24.0f
					   measureText:^CGSize(NSString *text, UIFont *font, CGSize limit,
						   NSLineBreakMode mode, NSInteger maxLines) {
						   return [text sizeWithFont:font constrainedToSize:limit lineBreakMode:mode];
					   }];
}
