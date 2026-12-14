#import "TGVideoCaptureGesture.h"

static const CGFloat kNoteCancelSlide = 110.0f;
static const CGFloat kNoteLockRise = 46.0f;
static const CGFloat kSlideDeadZone = 5.0f;

@implementation TGVideoCaptureGesture

+ (CGFloat)cancelSlide {
	return kNoteCancelSlide;
}

+ (CGFloat)lockRise {
	return kNoteLockRise;
}

+ (TGVideoCaptureHoldAction)actionForOffset:(CGPoint)offset {
	if (offset.x < -kNoteCancelSlide)
		return TGVideoCaptureHoldActionCancel;
	if (offset.y < -kNoteLockRise)
		return TGVideoCaptureHoldActionLock;
	return TGVideoCaptureHoldActionNone;
}

+ (CGFloat)slideForOffset:(CGPoint)offset {
	return MAX(0.0f, -offset.x - kSlideDeadZone);
}

+ (CGFloat)dragForSlide:(CGFloat)slide free:(CGFloat)free {
	return slide > free ? free - slide : 0.0f;
}

+ (CGFloat)riseForOffset:(CGPoint)offset {
	return MIN(kNoteLockRise, MAX(0.0f, -offset.y));
}

@end
