#import "TGWallpaperGradientPresetCell.h"
#import "TGWallpaperGradientPresetData.h"
#import "TGHexColour.h"
#import "TGImageRender.h"
#import "TGTheme.h"
#import <QuartzCore/QuartzCore.h>

static UIImage *TGWallpaperGradientPresetSwatch(NSInteger top, NSInteger bottom) {
	CGSize size = CGSizeMake(30, 30);
	return TGRenderImage(size, NO, 0.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();
		UIBezierPath *clip = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, size.width, size.height) cornerRadius:6];
		[clip addClip];
		NSArray *colours = @[ (id)TGColourFromHex((unsigned int)top).CGColor,
			(id)TGColourFromHex((unsigned int)bottom).CGColor ];
		CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
		CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colours, NULL);
		if (gradient) {
			CGContextDrawLinearGradient(context, gradient, CGPointZero, CGPointMake(0, size.height), 0);
			CGGradientRelease(gradient);
		}
		CGColorSpaceRelease(space);
	});
}

@implementation TGWallpaperGradientPresetCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	return [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier];
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGWallpaperGradientPresetData *preset = (TGWallpaperGradientPresetData *)data;
	[[TGTheme shared] styleCell:self];
	self.textLabel.text = preset.title;
	self.detailTextLabel.text = nil;
	self.imageView.image = TGWallpaperGradientPresetSwatch(preset.top, preset.bottom);
	self.accessoryType = preset.chosen ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
	self.selectionStyle = UITableViewCellSelectionStyleBlue;
}

@end
