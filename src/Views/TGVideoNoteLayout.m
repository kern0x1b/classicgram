#import "TGVideoNoteLayout.h"

#import "TGVideoCaptureArt.h"

static const CGFloat kCircleSide = 216.0f;
static const CGFloat kShadowInset = 19.0f;
static const CGFloat kRingSide = 234.0f;
static const CGFloat kRingWidth = 4.0f;
static const CGFloat kRimInsetAdjust = 2.0f;
static const CGFloat kWrapperMinY = 4.0f;
static const CGFloat kMuteBottomInset = 8.0f;
static const CGFloat kLockRightInset = 14.0f;
static const CGFloat kLockTopInset = 12.0f;
static const CGFloat kDefaultRowHeight = 43.0f;
static const CGFloat kDotSide = 9.0f;
static const CGFloat kDotLeft = 11.0f;
static const CGFloat kClockLeft = 26.0f;
static const CGFloat kClockWidth = 76.0f;
static const CGFloat kClockHeight = 20.0f;
static const CGFloat kSlideGap = 6.0f;
static const CGFloat kStopRightInset = 4.0f;
static const CGFloat kPlateHeight = 29.0f;
static const CGFloat kDiscardLeft = 5.0f;
static const CGFloat kDiscardWidth = 62.0f;
static const CGFloat kSendRightInset = 67.0f;
static const CGFloat kSendWidth = 62.0f;
static const CGFloat kHairHeight = 1.0f;

@implementation TGVideoNoteLayout

+ (instancetype)layoutForBounds:(CGRect)bounds
				  controlsFrame:(CGRect)controlsFrame
					  slideSize:(CGSize)slideSize
					 cancelSize:(CGSize)cancelSize
				   shadowHeight:(CGFloat)shadowHeight {
	return [[self alloc] initWithBounds:bounds
						  controlsFrame:controlsFrame
							  slideSize:slideSize
							 cancelSize:cancelSize
						   shadowHeight:shadowHeight];
}

- (instancetype)initWithBounds:(CGRect)bounds
				 controlsFrame:(CGRect)controlsFrame
					 slideSize:(CGSize)slideSize
					cancelSize:(CGSize)cancelSize
				  shadowHeight:(CGFloat)shadowHeight {
	self = [super init];
	if (self == nil)
		return nil;

	CGRect row = controlsFrame;
	if (CGRectIsEmpty(row))
		row = CGRectMake(0, bounds.size.height - kDefaultRowHeight, bounds.size.width, kDefaultRowHeight);
	_controlsRowFrame = row;

	_curtainFrame = CGRectMake(0, 0, bounds.size.width, CGRectGetMinY(row));

	CGFloat wrapperSide = kCircleSide + kShadowInset * 2;
	CGFloat wrapperY = floor((CGRectGetMinY(row) - wrapperSide) / 2);
	if (wrapperY < kWrapperMinY)
		wrapperY = kWrapperMinY;
	_wrapperFrame = CGRectMake(floor((bounds.size.width - wrapperSide) / 2), wrapperY, wrapperSide, wrapperSide);

	CGRect wrapperBounds = CGRectMake(0, 0, wrapperSide, wrapperSide);
	_rimFrame = CGRectInset(wrapperBounds, kShadowInset - kRimInsetAdjust, kShadowInset - kRimInsetAdjust);
	_circleFrame = CGRectMake(kShadowInset, kShadowInset, kCircleSide, kCircleSide);

	_ringFrame = CGRectMake(floor((wrapperSide - kRingSide) / 2), floor((wrapperSide - kRingSide) / 2),
		kRingSide, kRingSide);
	_ringPathFrame = CGRectInset(CGRectMake(0, 0, kRingSide, kRingSide), kRingWidth / 2, kRingWidth / 2);
	_ringLineWidth = kRingWidth;

	CGFloat muteSide = [TGVideoCaptureArt muteSide];
	CGRect circleBounds = CGRectMake(0, 0, kCircleSide, kCircleSide);
	_muteFrame = CGRectMake(floor(CGRectGetMidX(circleBounds) - muteSide / 2),
		CGRectGetMaxY(circleBounds) - muteSide - kMuteBottomInset,
		muteSide, muteSide);

	CGFloat lockWidth = [TGVideoCaptureArt lockWidth];
	CGFloat lockHeight = [TGVideoCaptureArt lockHeight];
	_lockPlateFrame = CGRectMake(bounds.size.width - lockWidth - kLockRightInset,
		CGRectGetMinY(row) - lockHeight - kLockTopInset, lockWidth, lockHeight);

	CGFloat height = row.size.height;
	_shadowFrame = CGRectMake(0, 0, row.size.width, shadowHeight);
	_hairFrame = CGRectMake(0, 0, row.size.width, kHairHeight);
	_dotFrame = CGRectMake(kDotLeft, floor((height - kDotSide) / 2), kDotSide, kDotSide);
	_clockFrame = CGRectMake(kClockLeft, floor((height - kClockHeight) / 2), kClockWidth, kClockHeight);

	_slideFrame = CGRectMake(floor((row.size.width - slideSize.width) / 2),
		floor((height - slideSize.height) / 2), slideSize.width, slideSize.height);
	_slideFree = MAX(0.0f, CGRectGetMinX(_slideFrame) - kSlideGap - CGRectGetMaxX(_clockFrame));

	_cancelFrame = CGRectMake(floor((row.size.width - cancelSize.width) / 2),
		floor((height - cancelSize.height) / 2), cancelSize.width, cancelSize.height);

	CGFloat controlSide = [TGVideoCaptureArt controlSide];
	_stopFrame = CGRectMake(row.size.width - controlSide - kStopRightInset,
		floor((height - controlSide) / 2), controlSide, controlSide);

	_discardFrame = CGRectMake(kDiscardLeft, floor((height - kPlateHeight) / 2), kDiscardWidth, kPlateHeight);
	_sendFrame = CGRectMake(row.size.width - kSendRightInset, floor((height - kPlateHeight) / 2),
		kSendWidth, kPlateHeight);

	return self;
}

@end
