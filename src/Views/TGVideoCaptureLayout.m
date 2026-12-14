#import "TGVideoCaptureLayout.h"

#import "TGVideoCaptureArt.h"

static const CGFloat kTallScreenHeight = 440.0f;
static const CGFloat kTopHeightTall = 112.0f;
static const CGFloat kTopHeightShort = 68.0f;
static const CGFloat kBottomHeightTall = 136.0f;
static const CGFloat kBottomHeightShort = 92.0f;

static const CGFloat kTopRowInset = 40.0f;
static const CGFloat kFlipCentreOffset = 13.0f;
static const CGFloat kCancelRightInset = 88.0f;
static const CGFloat kCancelWidth = 76.0f;
static const CGFloat kCancelHeight = 26.0f;
static const CGFloat kTimeBadgeLeft = 12.0f;
static const CGFloat kTimeBadgeWidth = 92.0f;
static const CGFloat kTimeBadgeHeight = 26.0f;
static const CGFloat kTimeDotSide = 8.0f;
static const CGFloat kTimeDotTop = 9.0f;
static const CGFloat kTimeLabelLeft = 14.0f;
static const CGFloat kTimeLabelTop = 3.0f;
static const CGFloat kTimeLabelWidth = 78.0f;
static const CGFloat kTimeLabelHeight = 20.0f;

static const CGFloat kShutterBottomInset = 14.0f;
static const CGFloat kPlateHeight = 43.0f;
static const CGFloat kPlateBottomInset = 20.0f;
static const CGFloat kPlateWidth = 130.0f;
static const CGFloat kPlateSideInset = 12.0f;

@implementation TGVideoCaptureLayout

+ (instancetype)layoutForBounds:(CGRect)bounds flipSize:(CGSize)flipSize {
	return [[self alloc] initWithBounds:bounds flipSize:flipSize];
}

- (instancetype)initWithBounds:(CGRect)bounds flipSize:(CGSize)flipSize {
	self = [super init];
	if (self == nil)
		return nil;

	CGFloat width = bounds.size.width;
	BOOL tall = bounds.size.height > kTallScreenHeight;

	_topHeight = tall ? kTopHeightTall : kTopHeightShort;
	_bottomHeight = tall ? kBottomHeightTall : kBottomHeightShort;

	_topPanelFrame = CGRectMake(0, 0, width, _topHeight);

	CGFloat row = _topHeight - kTopRowInset;
	_timeBadgeFrame = CGRectMake(kTimeBadgeLeft, row, kTimeBadgeWidth, kTimeBadgeHeight);
	_timeDotFrame = CGRectMake(0, kTimeDotTop, kTimeDotSide, kTimeDotSide);
	_timeLabelFrame = CGRectMake(kTimeLabelLeft, kTimeLabelTop, kTimeLabelWidth, kTimeLabelHeight);
	_flipFrame = CGRectMake((int)((width - flipSize.width) / 2),
		(int)(row + kFlipCentreOffset - flipSize.height / 2),
		flipSize.width, flipSize.height);
	_cancelFrame = CGRectMake(width - kCancelRightInset, row, kCancelWidth, kCancelHeight);

	CGFloat bottom = _bottomHeight;
	_bottomPanelFrame = CGRectMake(0, bounds.size.height - bottom, width, bottom);

	CGFloat side = [TGVideoCaptureArt shutterSide];
	_shutterFrame = CGRectMake((int)((width - side) / 2),
		(int)(bottom - side - kShutterBottomInset), side, side);
	_retakeFrame = CGRectMake(kPlateSideInset, (int)(bottom - kPlateHeight - kPlateBottomInset),
		kPlateWidth, kPlateHeight);
	_sendFrame = CGRectMake(width - kPlateWidth - kPlateSideInset,
		(int)(bottom - kPlateHeight - kPlateBottomInset), kPlateWidth, kPlateHeight);

	return self;
}

@end
