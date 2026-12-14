#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, TGVideoCaptureHoldAction) {
	TGVideoCaptureHoldActionNone = 0,
	TGVideoCaptureHoldActionCancel,
	TGVideoCaptureHoldActionLock
};

@interface TGVideoCaptureGesture : NSObject

+ (CGFloat)cancelSlide;
+ (CGFloat)lockRise;

+ (TGVideoCaptureHoldAction)actionForOffset:(CGPoint)offset;
+ (CGFloat)slideForOffset:(CGPoint)offset;
+ (CGFloat)dragForSlide:(CGFloat)slide free:(CGFloat)free;
+ (CGFloat)riseForOffset:(CGPoint)offset;

@end
