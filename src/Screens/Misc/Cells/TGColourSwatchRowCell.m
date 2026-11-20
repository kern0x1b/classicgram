#import "TGColourSwatchRowCell.h"
#import "TGColourSwatchRowData.h"
#import "TGHexColour.h"
#import "TGImageRender.h"
#import "TGTheme.h"

static UIImage *TGColourSwatchRowImage(NSInteger rgb) {
	CGRect rect = CGRectMake(0, 0, 28, 28);
	UIColor *colour = TGColourFromHex((unsigned int)rgb);
	return TGRenderImage(rect.size, NO, 0.0f, ^{
		UIBezierPath *path = [UIBezierPath bezierPathWithOvalInRect:rect];
		[colour setFill];
		[path fill];
	});
}

@implementation TGColourSwatchRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	return [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGColourSwatchRowData *row = (TGColourSwatchRowData *)data;
	[[TGTheme shared] styleCell:self];
	self.textLabel.text = row.title;
	self.imageView.image = row.rgb < 0 ? nil : TGColourSwatchRowImage(row.rgb);
	self.accessoryType = row.chosen ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
	self.selectionStyle = UITableViewCellSelectionStyleBlue;
}

@end
