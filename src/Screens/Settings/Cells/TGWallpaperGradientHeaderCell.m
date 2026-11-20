#import "TGWallpaperGradientHeaderCell.h"
#import "TGWallpaperGradientHeaderData.h"
#import "TGHexColour.h"
#import "TGImageRender.h"
#import "TGTheme.h"
#import "TGThemeGeometry.h"
#import <QuartzCore/QuartzCore.h>

static const CGFloat kWallpaperGradientPreviewHeight = 160;
static const CGFloat kWallpaperGradientMargin = 16;
static const CGFloat kWallpaperGradientSwatchDiameter = 40;

static UIImage *TGWallpaperGradientCircleSwatch(NSInteger colour, CGFloat diameter) {
	CGRect rect = CGRectMake(0, 0, diameter, diameter);
	return TGRenderImage(rect.size, NO, 0.0f, ^{
		UIBezierPath *path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(rect, 1, 1)];
		[TGColourFromHex((unsigned int)colour) setFill];
		[path fill];
		path.lineWidth = 2.0f;
		[[UIColor colorWithWhite:1.0f alpha:0.85f] setStroke];
		[path stroke];
	});
}

@interface TGWallpaperGradientHeaderCell ()

- (UIButton *)swatchButtonWithAction:(SEL)action;
- (id<TGWallpaperGradientHeaderDelegate>)headerDelegate;
- (void)updateGradient;

@end

@implementation TGWallpaperGradientHeaderCell {
	UIView *_preview;
	CAGradientLayer *_gradientLayer;
	UIButton *_topButton;
	UIButton *_bottomButton;
	NSInteger _top;
	NSInteger _bottom;
	NSInteger _rotation;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [[TGTheme shared] listBackgroundColour];
		self.contentView.backgroundColor = [[TGTheme shared] listBackgroundColour];

		UIView *preview = [[UIView alloc] initWithFrame:CGRectZero];
		preview.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		preview.clipsToBounds = YES;
		preview.layer.cornerRadius = [[TGTheme shared] mediaCornerRadius];
		UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(previewTapped)];
		[preview addGestureRecognizer:tap];

		CAGradientLayer *gradientLayer = [CAGradientLayer layer];
		[preview.layer addSublayer:gradientLayer];

		[self.contentView addSubview:preview];
		_preview = preview;
		_gradientLayer = gradientLayer;

		_topButton = [self swatchButtonWithAction:@selector(topSwatchTapped:)];
		_bottomButton = [self swatchButtonWithAction:@selector(bottomSwatchTapped:)];
		[self.contentView addSubview:_topButton];
		[self.contentView addSubview:_bottomButton];
	}
	return self;
}

- (UIButton *)swatchButtonWithAction:(SEL)action {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	[button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
	return button;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width;
	CGFloat previewWidth = width - kWallpaperGradientMargin * 2;
	_preview.frame = CGRectMake(kWallpaperGradientMargin, kWallpaperGradientMargin, previewWidth, kWallpaperGradientPreviewHeight);
	_gradientLayer.frame = _preview.bounds;
	CGFloat swatchY = CGRectGetMaxY(_preview.frame) - kWallpaperGradientSwatchDiameter / 2;
	_topButton.frame = CGRectMake(CGRectGetMinX(_preview.frame) + 12, swatchY, kWallpaperGradientSwatchDiameter, kWallpaperGradientSwatchDiameter);
	_bottomButton.frame = CGRectMake(CGRectGetMaxX(_preview.frame) - 12 - kWallpaperGradientSwatchDiameter, swatchY, kWallpaperGradientSwatchDiameter, kWallpaperGradientSwatchDiameter);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGWallpaperGradientHeaderData *header = (TGWallpaperGradientHeaderData *)data;
	_top = header.top;
	_bottom = header.bottom;
	_rotation = header.rotation;
	[self updateGradient];
}

- (void)updateGradient {
	_gradientLayer.frame = _preview.bounds;
	_gradientLayer.colors = @[ (id)TGColourFromHex((unsigned int)_top).CGColor,
		(id)TGColourFromHex((unsigned int)_bottom).CGColor ];
	CGPoint start;
	CGPoint end;
	TGWallpaperGradientPoints((CGFloat)_rotation, CGSizeMake(1, 1), &start, &end);
	_gradientLayer.startPoint = start;
	_gradientLayer.endPoint = end;
	[_topButton setImage:TGWallpaperGradientCircleSwatch(_top, kWallpaperGradientSwatchDiameter) forState:UIControlStateNormal];
	[_bottomButton setImage:TGWallpaperGradientCircleSwatch(_bottom, kWallpaperGradientSwatchDiameter) forState:UIControlStateNormal];
}

- (id<TGWallpaperGradientHeaderDelegate>)headerDelegate {
	UIResponder *responder = self.nextResponder;
	while (responder) {
		if ([responder conformsToProtocol:@protocol(TGWallpaperGradientHeaderDelegate)])
			return (id<TGWallpaperGradientHeaderDelegate>)responder;
		responder = responder.nextResponder;
	}
	return nil;
}

- (void)previewTapped {
	[[self headerDelegate] wallpaperGradientHeaderDidTapPreview];
}

- (void)topSwatchTapped:(UIButton *)sender {
	[[self headerDelegate] wallpaperGradientHeaderDidTapSwatchForTop:YES fromView:sender];
}

- (void)bottomSwatchTapped:(UIButton *)sender {
	[[self headerDelegate] wallpaperGradientHeaderDidTapSwatchForTop:NO fromView:sender];
}

@end
