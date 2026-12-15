#import <UIKit/UIKit.h>

@interface TGVideoCaptureLayout : NSObject

+ (instancetype)layoutForBounds:(CGRect)bounds flipSize:(CGSize)flipSize;

@property (nonatomic, readonly) CGFloat topHeight;
@property (nonatomic, readonly) CGFloat bottomHeight;

@property (nonatomic, readonly) CGRect topPanelFrame;
@property (nonatomic, readonly) CGRect timeBadgeFrame;
@property (nonatomic, readonly) CGRect timeDotFrame;
@property (nonatomic, readonly) CGRect timeLabelFrame;
@property (nonatomic, readonly) CGRect flipFrame;
@property (nonatomic, readonly) CGRect cancelFrame;

@property (nonatomic, readonly) CGRect bottomPanelFrame;
@property (nonatomic, readonly) CGRect shutterFrame;
@property (nonatomic, readonly) CGRect retakeFrame;
@property (nonatomic, readonly) CGRect sendFrame;

@end
