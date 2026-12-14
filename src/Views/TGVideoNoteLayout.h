#import <UIKit/UIKit.h>

@interface TGVideoNoteLayout : NSObject

+ (instancetype)layoutForBounds:(CGRect)bounds
				  controlsFrame:(CGRect)controlsFrame
					  slideSize:(CGSize)slideSize
					 cancelSize:(CGSize)cancelSize
				   shadowHeight:(CGFloat)shadowHeight;

@property (nonatomic, readonly) CGRect curtainFrame;
@property (nonatomic, readonly) CGRect wrapperFrame;
@property (nonatomic, readonly) CGRect rimFrame;
@property (nonatomic, readonly) CGRect circleFrame;
@property (nonatomic, readonly) CGRect ringFrame;
@property (nonatomic, readonly) CGRect ringPathFrame;
@property (nonatomic, readonly) CGFloat ringLineWidth;
@property (nonatomic, readonly) CGRect muteFrame;
@property (nonatomic, readonly) CGRect lockPlateFrame;

@property (nonatomic, readonly) CGRect controlsRowFrame;
@property (nonatomic, readonly) CGRect shadowFrame;
@property (nonatomic, readonly) CGRect hairFrame;
@property (nonatomic, readonly) CGRect dotFrame;
@property (nonatomic, readonly) CGRect clockFrame;
@property (nonatomic, readonly) CGRect slideFrame;
@property (nonatomic, readonly) CGRect cancelFrame;
@property (nonatomic, readonly) CGRect stopFrame;
@property (nonatomic, readonly) CGRect discardFrame;
@property (nonatomic, readonly) CGRect sendFrame;
@property (nonatomic, readonly) CGFloat slideFree;

@end
