#import <UIKit/UIKit.h>

typedef CGSize (^TGChatLayoutTextMeasure)(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines);

@interface TGChatLayoutMetrics : NSObject

@property (nonatomic, readonly) CGFloat bubbleCornerRadius;
@property (nonatomic, readonly) CGFloat bubbleBorderWidth;
@property (nonatomic, readonly) CGSize checksSize;
@property (nonatomic, readonly) CGFloat reactionRowHeight;
@property (nonatomic, readonly, copy) TGChatLayoutTextMeasure measureText;

- (instancetype)initWithBubbleCornerRadius:(CGFloat)bubbleCornerRadius
						  bubbleBorderWidth:(CGFloat)bubbleBorderWidth
								checksSize:(CGSize)checksSize
						  reactionRowHeight:(CGFloat)reactionRowHeight
								measureText:(TGChatLayoutTextMeasure)measureText NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end
